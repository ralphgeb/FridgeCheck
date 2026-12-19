import SwiftUI

struct LessonOutcome {
    var xp = 0
    var correct = 0
    var total = 0
    var badges: [Badge] = []
    var chapterDone: Chapter?
    var bonus: Double = 0
    var streak = 0
    var streakGrew = false
}

enum HomeworkStatus {
    case locked
    case active(done: [Bool])
    case finished
}

final class AppModel: ObservableObject {
    @Published var state: AppState {
        didSet {
            cachedLedger = nil
            if !demo { save() }
        }
    }
    @Published var today: Int
    /// Badges and trophies just earned, shown one by one as a celebration.
    @Published var celebrate: [Badge] = []
    @Published var selectedTab = 0

    private var cachedLedger: Ledger?
    let demo: Bool
    private let market = MarketEngine.shared

    init() {
        let args = ProcessInfo.processInfo.arguments
        let isDemo = args.contains("-namiDemo")
        demo = isDemo
        today = MarketEngine.shared.today
        if isDemo {
            state = DemoData.state(today: MarketEngine.shared.today)
        } else {
            state = Self.load() ?? AppState()
        }
        if let i = args.firstIndex(of: "-namiLang"), i + 1 < args.count, let l = Lang(rawValue: args[i + 1]) {
            state.settings.lang = l
        }
        if let i = args.firstIndex(of: "-namiTab"), i + 1 < args.count, let t = Int(args[i + 1]) {
            selectedTab = t
        }
        if args.contains("-namiOnboarding") { state.onboarded = false }
        Loc.lang = state.settings.lang
        Haptics.enabled = state.settings.haptics
        market.ensure(today + 1)
    }

    // MARK: Saving

    private static var fileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("nami-state.json")
    }

    private static func load() -> AppState? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(AppState.self, from: data)
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: Self.fileURL, options: .atomic)
    }

    /// Called when the app comes to the front: a new morning may have started.
    func refresh() {
        let d = market.today
        if d != today || cachedLedger == nil {
            today = d
            market.ensure(d + 1)
            cachedLedger = nil
        }
        if state.onboarded {
            checkHomework()
            awardBadges()
            Notifier.reschedule(self)
        }
    }

    // MARK: Language and look

    var lang: Lang { state.settings.lang }

    func setLanguage(_ l: Lang) {
        Loc.lang = l
        state.settings.lang = l
        Notifier.reschedule(self)
    }

    // MARK: Money

    var ledger: Ledger {
        if let c = cachedLedger { return c }
        let l = Ledger.build(state, through: today)
        cachedLedger = l
        return l
    }

    func price(_ t: String, _ day: Int? = nil) -> Double { market.price(t, day ?? today) }
    func change(_ t: String) -> Double { market.change(t, today) }

    func isUnlocked(_ c: Company) -> Bool {
        guard let ch = c.unlockChapter else { return true }
        return chapterLessonsDone(ch)
    }

    @discardableResult
    func buy(_ t: String, amount: Double, reason: TradeReason?) -> Bool {
        let p = price(t)
        guard amount >= 1, amount <= ledger.cash + 0.005, p > 0 else { return false }
        let spend = min(amount, ledger.cash)
        state.trades.append(Trade(day: today, ticker: t, side: .buy, shares: spend / p, price: p, reason: reason))
        Haptics.success()
        afterAction()
        return true
    }

    @discardableResult
    func sell(_ t: String, shares: Double, reason: TradeReason?) -> Bool {
        guard let h = ledger.holdings[t], shares > 0 else { return false }
        let s = min(shares, h.shares)
        state.trades.append(Trade(day: today, ticker: t, side: .sell, shares: s, price: price(t), reason: reason))
        Haptics.success()
        afterAction()
        return true
    }

    private func afterAction() {
        checkHomework()
        awardBadges()
    }

    // MARK: Morning brief

    var isNewMorning: Bool { !state.checkins.contains(today) }

    func checkIn() {
        guard state.onboarded, !state.checkins.contains(today) else { return }
        state.checkins.append(today)
        addXP(2, counts: false)
        if Calendar.current.component(.hour, from: Date()) < 8 { earn("earlyBird") }
        afterAction()
    }

    /// The day's biggest stories, with a reason for every big mover.
    func brief(_ day: Int? = nil) -> [NewsItem] {
        let d = day ?? today
        var items = market.news(d).filter { $0.kind != .earningsSoon && $0.kind != .dividend }
        let covered = Set(items.compactMap(\.ticker))
        let movers = Market.stocks
            .map { ($0, market.change($0.ticker, d)) }
            .filter { !covered.contains($0.0.ticker) }
            .sorted { abs($0.1) > abs($1.1) }
            .prefix(max(0, 3 - items.count))
        items += movers.map { market.reason($0.0.ticker, d) }
        return Array(items.prefix(4))
    }

    func upcoming(_ day: Int? = nil) -> [NewsItem] {
        market.news(day ?? today).filter { $0.kind == .earningsSoon }
    }

    // MARK: Predictions

    var todaysPredictions: [Prediction] { state.predictions.filter { $0.day == today } }

    func predict(_ t: String, up: Bool) {
        guard !state.predictions.contains(where: { $0.day == today && $0.ticker == t }) else { return }
        state.predictions.append(Prediction(day: today, ticker: t, up: up))
        Haptics.tap()
        afterAction()
    }

    /// nil until the next morning reveals it.
    func result(_ p: Prediction) -> Bool? {
        guard today > p.day else { return nil }
        let a = market.price(p.ticker, p.day), b = market.price(p.ticker, p.day + 1)
        return (b >= a) == p.up
    }

    var correctPredictions: Int { state.predictions.filter { result($0) == true }.count }
    var resolvedPredictions: Int { state.predictions.filter { result($0) != nil }.count }

    /// Today's suggested company to predict: rotates through the market.
    var predictionPick: Company {
        let options = Market.stocks.filter { isUnlocked($0) }
        return options[(today * 7) % max(1, options.count)]
    }

    // MARK: Learning

    func isDone(_ lessonID: String) -> Bool { state.lessons[lessonID] != nil }

    func chapterLessonsDone(_ id: Int) -> Bool {
        guard let c = Curriculum.chapters.first(where: { $0.id == id }) else { return false }
        return c.lessons.allSatisfy { isDone($0.id) }
    }

    func isChapterOpen(_ c: Chapter) -> Bool { c.id == 1 || chapterLessonsDone(c.id - 1) }

    func isLessonOpen(_ l: Lesson) -> Bool {
        guard let c = Curriculum.chapter(of: l.id), isChapterOpen(c), let i = c.lessons.firstIndex(where: { $0.id == l.id }) else { return false }
        return i == 0 || isDone(c.lessons[i - 1].id)
    }

    var nextLesson: Lesson? { Curriculum.allLessons.first { !isDone($0.id) } }

    var lessonsDone: Int { state.lessons.count }
    var chaptersDone: Int { Curriculum.chapters.filter { chapterLessonsDone($0.id) }.count }

    var accuracy: Double {
        let c = state.lessons.values.reduce(0) { $0 + $1.correct }
        let t = state.lessons.values.reduce(0) { $0 + $1.total }
        return t > 0 ? Double(c) / Double(t) : 0
    }

    func complete(_ lesson: Lesson, correct: Int, total: Int) -> LessonOutcome {
        var out = LessonOutcome()
        let first = state.lessons[lesson.id] == nil
        let perfect = correct == total
        let xp = (first ? 15 : 5) + (perfect ? 5 : 0)
        let before = state.streak
        if first || (state.lessons[lesson.id]?.correct ?? 0) < correct {
            state.lessons[lesson.id] = LessonResult(correct: correct, total: total, xp: xp, day: today)
        }
        addXP(xp)
        out.xp = xp
        out.correct = correct
        out.total = total
        out.streak = state.streak
        out.streakGrew = state.streak > before

        if first, let ch = Curriculum.chapter(of: lesson.id), chapterLessonsDone(ch.id) {
            out.chapterDone = ch
            out.bonus = 1000
            state.bonuses.append(Bonus(day: today, amount: 1000,
                                       titleEN: "Chapter \(ch.id) reward: \(ch.title.en)",
                                       titleAR: "مكافأة الفصل \(ch.id): \(ch.title.ar)"))
            if state.homeworkStart[ch.id] == nil { state.homeworkStart[ch.id] = today }
        }
        out.badges = awardBadges()
        return out
    }

    // MARK: XP and streaks

    var xpToday: Int { state.xpByDay[today] ?? 0 }
    var goalProgress: Double { Double(xpToday) / Double(max(1, state.settings.dailyGoal)) }

    /// The streak as it stands now (it breaks if yesterday was missed and no freeze covers it).
    var currentStreak: Int {
        let gap = today - state.lastLearnDay
        if gap <= 1 { return state.streak }
        return gap - 1 <= state.freezes ? state.streak : 0
    }

    var learnedToday: Bool { state.lastLearnDay == today }

    func addXP(_ n: Int, counts: Bool = true) {
        state.totalXP += n
        state.xpByDay[today, default: 0] += n
        guard counts, state.lastLearnDay != today else { return }
        let gap = today - state.lastLearnDay - 1
        if state.lastLearnDay < 0 || gap > state.freezes {
            state.streak = 1
        } else {
            if gap > 0 {
                state.freezes -= gap
                state.freezeUsedDays += (1...gap).map { today - $0 }
            }
            state.streak += 1
        }
        state.lastLearnDay = today
        state.bestStreak = max(state.bestStreak, state.streak)
        if state.streak % 7 == 0 { state.freezes = min(2, state.freezes + 1) }
    }

    // MARK: Daily quiz

    /// One question a day from lessons already done: a little review keeps it fresh.
    var dailyQuiz: (lesson: Lesson, card: Card)? {
        let pool = Curriculum.allLessons.filter { isDone($0.id) }.flatMap { l in l.cards.filter(\.isQuestion).map { (l, $0) } }
        guard !pool.isEmpty else { return nil }
        return pool[(today * 31 + 7) % pool.count]
    }

    var quizDoneToday: Bool { state.quizDays.contains(today) }

    func finishQuiz(correct: Bool) {
        guard !quizDoneToday else { return }
        state.quizDays.append(today)
        addXP(correct ? 5 : 2)
        afterAction()
    }

    // MARK: Homework

    func homework(_ c: Chapter) -> HomeworkStatus {
        if state.homeworkDone[c.id] != nil { return .finished }
        guard let start = state.homeworkStart[c.id] else { return .locked }
        return .active(done: c.homework.goals.map { goalMet($0, since: start) })
    }

    var activeHomework: [Chapter] {
        Curriculum.chapters.filter { if case .active = homework($0) { return true } else { return false } }
    }

    func goalMet(_ g: Goal, since start: Int) -> Bool {
        let l = ledger
        let trades = state.trades.filter { $0.day >= start }
        switch g {
        case .trades(let n): return trades.count >= n
        case .reasons(let n): return trades.filter { $0.reason != nil }.count >= n
        case .checkins(let n): return state.checkins.filter { $0 >= start }.count >= n
        case .predictions(let n): return state.predictions.filter { $0.day >= start }.count >= n
        case .correctPredictions(let n): return state.predictions.filter { $0.day >= start && result($0) == true }.count >= n
        case .longChart: return state.sawLongChart
        case .holdDays(let n): return l.holdings.values.contains { today - $0.since >= n }
        case .cashAtLeast(let p): return !l.holdings.isEmpty && l.cash / max(1, l.value) >= p
        case .sectors(let n): return l.sectors.count >= n
        case .own(let t): return l.holdings[t] != nil
        case .dividend: return l.dividends.contains { $0.day >= start }
        case .maxWeight(let p): return !l.holdings.isEmpty && (l.weights(today).first?.weight ?? 1) <= p
        case .holdings(let n): return l.holdings.count >= n
        case .lessonsReviewed(let n): return state.quizDays.filter { $0 >= start }.count >= n
        }
    }

    func checkHomework() {
        for c in Curriculum.chapters {
            guard case .active(let done) = homework(c), done.allSatisfy({ $0 }) else { continue }
            state.homeworkDone[c.id] = today
            state.bonuses.append(Bonus(day: today, amount: c.homework.reward,
                                       titleEN: "Homework done: \(c.homework.title.en)",
                                       titleAR: "أنجزت الواجب: \(c.homework.title.ar)"))
            addXP(30)
            earn("homework1")
        }
    }

    // MARK: Badges

    func has(_ id: String) -> Bool { state.badges[id] != nil }

    private func earn(_ id: String) {
        guard state.badges[id] == nil, let b = Badges.badge(id) else { return }
        state.badges[id] = Date()
        if !demo { celebrate.append(b) }
    }

    @discardableResult
    func awardBadges() -> [Badge] {
        let before = Set(state.badges.keys)
        let l = ledger
        if lessonsDone >= 1 { earn("firstLesson") }
        if !state.trades.isEmpty { earn("firstTrade") }
        if state.bestStreak >= 3 { earn("streak3") }
        if state.bestStreak >= 7 { earn("streak7") }
        if state.bestStreak >= 30 { earn("streak30") }
        if state.lessons.values.filter(\.perfect).count >= 5 { earn("perfect") }
        if state.trades.filter({ $0.reason != nil }).count >= 10 { earn("thinker") }
        if l.realized > 0.01 { earn("inGreen") }
        if l.sectors.count >= 4 { earn("diversified") }
        if l.holdings["N10"] != nil { earn("wholeMarket") }
        if l.holdings["SAFE"] != nil { earn("safetyNet") }
        if !l.dividends.isEmpty { earn("dividend") }
        if l.holdings.values.contains(where: { today - $0.since >= 30 }) { earn("patient") }
        if correctPredictions >= 5 { earn("predictor") }
        if l.cameBack { earn("comeback") }
        if state.quizDays.count >= 7 { earn("quiz7") }
        if state.classInfo != nil { earn("classmate") }
        if chaptersDone >= 4 { earn("halfway") }
        if chaptersDone >= 8 { earn("graduate") }
        if state.totalXP >= 1000 { earn("xp1000") }
        if !state.trades.isEmpty {
            if l.gainPct >= 0.05 { earn("return5") }
            if l.gainPct >= 0.15 { earn("return15") }
            if l.gainPct >= 0.30 { earn("return30") }
            if let r = vsIndex, r.days >= 20, r.mine > r.index { earn("beatIndex") }
        }
        return state.badges.keys.filter { !before.contains($0) }.compactMap { Badges.badge($0) }
    }

    /// Your return since your first trade vs the Nami 10 over the same days.
    var vsIndex: (mine: Double, index: Double, days: Int)? {
        guard let first = state.trades.map(\.day).min() else { return nil }
        let l = ledger
        guard let start = l.values.first(where: { $0.day == first }) else { return nil }
        let bonusesSince = state.bonuses.filter { $0.day > first }.reduce(0) { $0 + $1.amount }
        let mine = (l.value - bonusesSince) / max(1, start.value) - 1
        let idx = market.price("N10", today) / market.price("N10", first) - 1
        return (mine, idx, today - first)
    }

    // MARK: Class

    func joinClass(_ code: String) -> Bool {
        let c = code.trimmingCharacters(in: .whitespaces).uppercased()
        guard c.count >= 4 else { return false }
        state.classInfo = ClassInfo(code: c, name: c.hasPrefix("NAMI") ? "8B Money Club" : "Class \(c)",
                                    teacher: c.hasPrefix("NAMI") ? "Ms. Haddad" : "", joinedDay: today)
        earn("classmate")
        return true
    }

    func leaveClass() { state.classInfo = nil }

    // MARK: Start and reset

    func finishOnboarding() {
        state.onboarded = true
        state.startDay = today
        state.lastSeenDay = today
        Notifier.requestAndSchedule(self)
    }

    func resetEverything() {
        let keep = state.settings
        var s = AppState()
        s.settings = keep
        s.profile = state.profile
        s.onboarded = true
        s.startDay = today
        state = s
    }
}
