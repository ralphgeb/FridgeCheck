import SwiftUI

struct TodayView: View {
    @EnvironmentObject var model: AppModel
    @State private var lesson: Lesson?
    @State private var company: Company?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    PortfolioHero()
                        .onTapGesture { model.selectedTab = 3 }
                    MorningBrief(company: $company)
                    ContinueLearning(lesson: $lesson)
                    PredictionCard()
                    if let q = model.dailyQuiz { DailyQuizCard(lesson: q.lesson, card: q.card) }
                    ForEach(model.activeHomework) { HomeworkCard(chapter: $0) }
                    UpcomingCard(company: $company)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
                .readable()
            }
            .background(Theme.bg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .fullScreenCover(item: $lesson) { LessonPlayer(lesson: $0) }
            .sheet(item: $company) { c in NavigationStack { CompanyView(company: c) } }
            .onAppear { model.checkIn() }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Avatar(emoji: model.state.profile.emoji, color: ProfileColors.color(model.state.profile.color), size: 46)
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting).font(.h2).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
                Text(Fmt.date(MarketEngine.shared.date(of: model.today))).font(.small).foregroundStyle(Theme.ink2)
            }
            Spacer()
            StreakChip()
        }
        .padding(.top, 8)
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        let name = model.state.profile.name
        let hi = h < 12 ? tr("Good morning", "صباح الخير") : (h < 18 ? tr("Good afternoon", "مساء الخير") : tr("Good evening", "مساء الخير"))
        return name.isEmpty ? hi : (model.lang == .ar ? "\(hi) يا \(name)" : "\(hi), \(name)")
    }
}

struct StreakChip: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let s = model.currentStreak
        HStack(spacing: 4) {
            Image(systemName: "flame.fill").foregroundStyle(model.learnedToday ? Theme.tangerine : Theme.ink3)
            Text("\(s)").font(.rounded(16, .heavy)).foregroundStyle(model.learnedToday ? Theme.tangerine : Theme.ink2)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Theme.card, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 0.5))
    }
}

/// The big glossy card: what your practice money is worth this morning.
struct PortfolioHero: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let l = model.ledger
        let dayAmt = l.dayChangeAmount()
        let spark = l.values.suffix(30).map(\.value)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(tr("Practice portfolio", "محفظة التدريب"), systemImage: "sparkles")
                    .font(.rounded(13, .bold)).foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text(model.isNewMorning ? tr("New morning", "صباح جديد") : tr("Market open", "السوق مفتوح"))
                    .font(.tiny).foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.white.opacity(0.2), in: Capsule())
            }
            Text(Fmt.money(l.value, decimals: 2)).font(.hero).foregroundStyle(.white)
                .minimumScaleFactor(0.6).lineLimit(1)
                .contentTransition(.numericText())
            HStack(spacing: 8) {
                Label("\(Fmt.money(dayAmt, decimals: 2, sign: true))  \(Fmt.pct(l.dayChange(model.today)))",
                      systemImage: dayAmt >= 0 ? "arrow.up.right" : "arrow.down.right")
                    .font(.rounded(14, .bold)).foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.white.opacity(0.2), in: Capsule())
                Text(tr("today", "اليوم")).font(.small).foregroundStyle(.white.opacity(0.8))
                Spacer()
            }
            if spark.count > 2 {
                Sparkline(values: spark, color: .white).frame(height: 46).opacity(0.9)
            }
            HStack {
                Text(tr("Since you started", "منذ بدأت")).font(.small).foregroundStyle(.white.opacity(0.8))
                Spacer()
                Text("\(Fmt.money(l.gain, decimals: 0, sign: true)) · \(Fmt.pct(l.gainPct))").font(.rounded(14, .bold)).foregroundStyle(.white)
            }
        }
        .padding(18)
        .background {
            ZStack {
                Theme.brandGradient
                Circle().fill(.white.opacity(0.12)).frame(width: 220).offset(x: 140, y: -90)
                Circle().fill(.white.opacity(0.08)).frame(width: 160).offset(x: -150, y: 90)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Theme.violet.opacity(0.35), radius: 16, y: 8)
    }
}

struct MorningBrief: View {
    @EnvironmentObject var model: AppModel
    @Binding var company: Company?
    var body: some View {
        let items = model.brief()
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "sunrise.fill").foregroundStyle(Theme.sun)
                Text(tr("Morning brief", "موجز الصباح")).font(.h2).foregroundStyle(Theme.ink)
                Spacer()
                Text(tr("Why things moved", "لماذا تحرّكت الأسعار")).font(.small).foregroundStyle(Theme.ink2)
            }
            VStack(spacing: 14) {
                ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                    Button {
                        if let t = item.ticker { company = Market.company(t) }
                    } label: {
                        NewsRow(item: item, expanded: i < 2)
                    }
                    .buttonStyle(.plain)
                    if i < items.count - 1 { Divider().overlay(Theme.line) }
                }
            }
            .card()
            yourMovers
        }
    }

    @ViewBuilder private var yourMovers: some View {
        let hs = model.ledger.holdings.values.filter { $0.company?.kind == .stock }
            .sorted { abs(model.change($0.ticker)) > abs(model.change($1.ticker)) }
        if let top = hs.first, let c = top.company {
            let ch = model.change(top.ticker)
            Button { company = c } label: {
                HStack(spacing: 10) {
                    Image(systemName: "person.fill.viewfinder").foregroundStyle(Theme.violet)
                    Text(ch >= 0
                         ? tr("Your biggest mover: \(c.name.s)", "أكبر متحرك لديك: \(c.name.s)")
                         : tr("Your biggest mover: \(c.name.s)", "أكبر متحرك لديك: \(c.name.s)"))
                        .font(.rounded(14, .semibold)).foregroundStyle(Theme.ink)
                    Spacer()
                    ChangePill(change: ch)
                    Image(systemName: "chevron.forward").font(.caption.bold()).foregroundStyle(Theme.ink3)
                }
                .card(padding: 14, color: Theme.violet.opacity(0.08))
            }
            .buttonStyle(.plain)
        }
    }
}

struct ContinueLearning: View {
    @EnvironmentObject var model: AppModel
    @Binding var lesson: Lesson?
    var body: some View {
        let goal = model.state.settings.dailyGoal
        HStack(spacing: 14) {
            ZStack {
                ProgressRing(progress: model.goalProgress, color: model.goalProgress >= 1 ? Theme.up : Theme.violet, width: 7)
                    .frame(width: 58, height: 58)
                VStack(spacing: 0) {
                    Text("\(model.xpToday)").font(.rounded(16, .heavy)).foregroundStyle(Theme.ink)
                    Text("/\(goal) XP").font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink2)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                if let next = model.nextLesson, let ch = Curriculum.chapter(of: next.id) {
                    Text(tr("Chapter \(ch.id) · \(ch.title.s)", "الفصل \(ch.id) · \(ch.title.s)")).font(.tiny).foregroundStyle(ch.color)
                    Text(next.title.s).font(.h3).foregroundStyle(Theme.ink)
                    Text(model.goalProgress >= 1 ? tr("Daily goal done! 🎉", "أنجزت هدف اليوم! 🎉") : tr("About 3 minutes", "حوالي ٣ دقائق"))
                        .font(.small).foregroundStyle(Theme.ink2)
                } else {
                    Text(tr("You finished every chapter! 🎓", "أنهيت كل الفصول! 🎓")).font(.h3).foregroundStyle(Theme.ink)
                }
            }
            Spacer(minLength: 0)
            if let next = model.nextLesson {
                Button {
                    lesson = next
                } label: {
                    Image(systemName: "play.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 50, height: 50)
                        .background(Curriculum.chapter(of: next.id)?.color ?? Theme.violet, in: Circle())
                }
            }
        }
        .card()
    }
}

struct PredictionCard: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let c = model.predictionPick
        let mine = model.todaysPredictions.first { $0.ticker == c.ticker }
        let last = model.state.predictions.filter { $0.day == model.today - 1 }.first
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "sparkles").foregroundStyle(Theme.indigo)
                Text(tr("Guess tomorrow", "خمّن الغد")).font(.h3).foregroundStyle(Theme.ink)
                Spacer()
                if model.resolvedPredictions > 0 {
                    Text(tr("\(model.correctPredictions)/\(model.resolvedPredictions) right", "\(model.correctPredictions)/\(model.resolvedPredictions) صحيحة"))
                        .font(.tiny).foregroundStyle(Theme.ink2)
                }
            }
            if let last, let r = model.result(last), let lc = Market.company(last.ticker) {
                HStack(spacing: 8) {
                    Image(systemName: r ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(r ? Theme.up : Theme.down)
                    Text(r ? tr("Yesterday you called \(lc.name.s) right! +5 XP", "توقعك أمس لـ\(lc.name.s) كان صحيحًا! +٥ نقاط")
                           : tr("Yesterday's guess on \(lc.name.s) missed. Nobody gets them all!", "تخمين الأمس لـ\(lc.name.s) لم يصب. لا أحد يصيب دائمًا!"))
                        .font(.small).foregroundStyle(Theme.ink2)
                }
            }
            HStack(spacing: 12) {
                IconTile(symbol: c.symbol, color: c.color, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.name.s).font(.h3).foregroundStyle(Theme.ink)
                    Text(tr("Up or down by tomorrow morning?", "صعود أم هبوط بحلول صباح الغد؟")).font(.small).foregroundStyle(Theme.ink2)
                }
                Spacer()
            }
            if let mine {
                HStack {
                    Image(systemName: mine.up ? "arrow.up.circle.fill" : "arrow.down.circle.fill").foregroundStyle(mine.up ? Theme.up : Theme.down)
                    Text(tr("Locked in. Come back tomorrow at 6:00 to see.", "تم التثبيت. عُد غدًا في السادسة لترى."))
                        .font(.rounded(14, .semibold)).foregroundStyle(Theme.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Theme.card2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                HStack(spacing: 10) {
                    Button { model.predict(c.ticker, up: true) } label: {
                        Label(tr("Up", "صعود"), systemImage: "arrow.up")
                    }.buttonStyle(BigButton(color: Theme.up))
                    Button { model.predict(c.ticker, up: false) } label: {
                        Label(tr("Down", "هبوط"), systemImage: "arrow.down")
                    }.buttonStyle(BigButton(color: Theme.down))
                }
            }
        }
        .card()
    }
}

struct DailyQuizCard: View {
    @EnvironmentObject var model: AppModel
    let lesson: Lesson
    let card: Card
    @State private var picked: Int?

    var body: some View {
        let p = parts
        let q = p.0
        let options = p.1
        let answer = p.2
        let explain = p.3
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "questionmark.bubble.fill").foregroundStyle(Theme.violet)
                Text(tr("Daily quiz", "اختبار اليوم")).font(.h3).foregroundStyle(Theme.ink)
                Spacer()
                Chip(text: "+5 XP", color: Theme.violet)
            }
            Text(q).font(.rounded(16, .semibold)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            if model.quizDoneToday && picked == nil {
                Label(tr("Done for today. New question tomorrow!", "أنجزته اليوم. سؤال جديد غدًا!"), systemImage: "checkmark.seal.fill")
                    .font(.small).foregroundStyle(Theme.up)
            } else {
                ForEach(Array(options.enumerated()), id: \.offset) { i, o in
                    Button {
                        guard picked == nil else { return }
                        picked = i
                        i == answer ? Haptics.success() : Haptics.error()
                        model.finishQuiz(correct: i == answer)
                    } label: {
                        HStack {
                            Text(o).font(.rounded(15, .semibold)).multilineTextAlignment(.leading)
                            Spacer()
                            if let picked, i == answer { Image(systemName: "checkmark.circle.fill") }
                            else if picked == i { Image(systemName: "xmark.circle.fill") }
                        }
                        .foregroundStyle(color(i, answer))
                        .padding(12)
                        .background(bg(i, answer), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                if picked != nil {
                    Text(explain).font(.small).foregroundStyle(Theme.ink2)
                }
            }
        }
        .card()
    }

    private var parts: (String, [String], Int, String) {
        switch card {
        case .choice(let q, let o, let a, let e, _): (q.s, o.map(\.s), a, e.s)
        case .truth(let s, let t, let e, _): (s.s, [tr("True", "صحيح"), tr("False", "خطأ")], t ? 0 : 1, e.s)
        case .info(let t, let b, _): (t.s, [], 0, b.s)
        }
    }

    private func color(_ i: Int, _ a: Int) -> Color {
        guard let picked else { return Theme.ink }
        if i == a { return Theme.up }
        return i == picked ? Theme.down : Theme.ink3
    }

    private func bg(_ i: Int, _ a: Int) -> Color {
        guard let picked else { return Theme.card2 }
        if i == a { return Theme.up.opacity(0.14) }
        return i == picked ? Theme.down.opacity(0.12) : Theme.card2
    }
}

struct HomeworkCard: View {
    @EnvironmentObject var model: AppModel
    let chapter: Chapter
    var body: some View {
        let hw = chapter.homework
        let done: [Bool] = { if case .active(let d) = model.homework(chapter) { return d }; return hw.goals.map { _ in true } }()
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                IconTile(symbol: "backpack.fill", color: chapter.color, size: 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text(tr("Homework · Chapter \(chapter.id)", "واجب · الفصل \(chapter.id)")).font(.tiny).foregroundStyle(chapter.color)
                    Text(hw.title.s).font(.h3).foregroundStyle(Theme.ink)
                }
                Spacer()
                Chip(text: Fmt.money(hw.reward, decimals: 0, sign: true), symbol: "gift.fill", color: Theme.up)
            }
            Text(hw.brief.s).font(.small).foregroundStyle(Theme.ink2).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(hw.goals.enumerated()), id: \.offset) { i, g in
                HStack(spacing: 10) {
                    Image(systemName: done[safe: i] == true ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(done[safe: i] == true ? Theme.up : Theme.ink3)
                    Text(g.text.s).font(.rounded(14, .medium)).foregroundStyle(done[safe: i] == true ? Theme.ink2 : Theme.ink)
                        .strikethrough(done[safe: i] == true)
                }
            }
            ProgressBar(progress: Double(done.filter { $0 }.count) / Double(max(1, done.count)), color: chapter.color, height: 8)
        }
        .card()
    }
}

struct UpcomingCard: View {
    @EnvironmentObject var model: AppModel
    @Binding var company: Company?
    var body: some View {
        let soon = model.upcoming()
        if !soon.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label(tr("Coming up tomorrow", "قادم غدًا"), systemImage: "calendar.badge.clock").font(.h3).foregroundStyle(Theme.ink)
                ForEach(soon) { item in
                    Button { if let t = item.ticker { company = Market.company(t) } } label: { NewsRow(item: item) }
                        .buttonStyle(.plain)
                }
            }
            .card()
        }
    }
}

enum ProfileColors {
    static let all: [Color] = [Theme.violet, Theme.coral, Theme.mint, Theme.sky, Theme.sun, Theme.pink, Theme.teal, Theme.indigo]
    static func color(_ i: Int) -> Color { all[(i % all.count + all.count) % all.count] }
}
