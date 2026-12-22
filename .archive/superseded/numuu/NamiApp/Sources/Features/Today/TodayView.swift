import SwiftUI

struct TodayView: View {
    @EnvironmentObject var model: AppModel
    @State private var lesson: Lesson?
    @State private var company: Company?
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    if size == .regular {
                        // iPad: money on the left, news and challenges on the right
                        HStack(alignment: .top, spacing: 22) {
                            VStack(alignment: .leading, spacing: 18) { money }
                            VStack(alignment: .leading, spacing: 18) { news }
                        }
                    } else {
                        money
                        news
                    }
                }
                .padding(.horizontal, size == .regular ? 28 : 18)
                .padding(.bottom, 40)
                .readable(size == .regular ? 1100 : 720)
            }
            .background(Theme.bg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .fullScreenCover(item: $lesson) { LessonPlayer(lesson: $0) }
            .sheet(item: $company) { c in NavigationStack { CompanyView(company: c) } }
            .onAppear { model.checkIn() }
        }
    }

    @ViewBuilder private var money: some View {
        BalanceCard()
            .onTapGesture { model.selectedTab = 3 }
        QuickActions(lesson: $lesson)
        StatTilesRow()
        ContinueLearning(lesson: $lesson)
    }

    @ViewBuilder private var news: some View {
        MorningBrief(company: $company)
        SectionTitle(text: tr("Today's challenges", "تحديات اليوم"))
        PredictionCard()
        if let q = model.dailyQuiz { DailyQuizCard(lesson: q.lesson, card: q.card) }
        ForEach(model.activeHomework) { HomeworkCard(chapter: $0) }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Avatar(emoji: model.state.profile.emoji, color: ProfileColors.color(model.state.profile.color), size: 44)
            VStack(alignment: .leading, spacing: 1) {
                Text(greeting).font(.rounded(14, .medium)).foregroundStyle(Theme.ink2)
                Text(model.state.profile.name.isEmpty ? tr("Your money", "أموالك") : model.state.profile.name)
                    .font(.rounded(22, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
            }
            Spacer()
            StreakChip()
        }
        .padding(.top, 10)
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 12 ? tr("Good morning 👋", "صباح الخير 👋") : (h < 18 ? tr("Good afternoon 👋", "مساء الخير 👋") : tr("Good evening 👋", "مساء الخير 👋"))
    }
}

struct StreakChip: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let s = model.currentStreak
        let on = model.learnedToday
        HStack(spacing: 4) {
            Image(systemName: "flame.fill").foregroundStyle(on ? Theme.tangerine : Theme.ink3)
            Text("\(s)").font(.rounded(16, .bold)).foregroundStyle(on ? Theme.tangerine : Theme.ink2)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(on ? Theme.tint(Theme.tangerine, 0.12) : Theme.card, in: Capsule())
        .shadow(color: Theme.shadow.opacity(on ? 0 : 0.06), radius: 8, y: 3)
    }
}

/// The balance, Revolut-style: one big number, today's move, and a soft line of the last month.
struct BalanceCard: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let l = model.ledger
        let dayAmt = l.dayChangeAmount()
        let day = l.dayChange(model.today)
        let spark = l.values.suffix(30).map(\.value)
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "briefcase.fill").font(.system(size: 12, weight: .semibold))
                Text(tr("Practice money", "مال التدريب"))
                Spacer()
                Text(model.isNewMorning ? tr("New morning ☀️", "صباح جديد ☀️") : tr("Market open", "السوق مفتوح"))
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(Theme.tint(Theme.up, 0.12), in: Capsule())
                    .foregroundStyle(Theme.up)
            }
            .font(.rounded(13, .semibold)).foregroundStyle(Theme.ink2)
            Text(Fmt.money(l.value, decimals: 2))
                .font(.system(size: 40, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                .minimumScaleFactor(0.6).lineLimit(1)
                .contentTransition(.numericText())
                .padding(.top, 6)
            HStack(spacing: 6) {
                Text(Fmt.money(dayAmt, decimals: 2, sign: true)).font(.rounded(14, .semibold)).foregroundStyle(Theme.change(day))
                ChangePill(change: day)
                Text(tr("today", "اليوم")).font(.rounded(13)).foregroundStyle(Theme.ink3)
            }
            if spark.count > 2 {
                Sparkline(values: spark, color: Theme.violet, fill: true).frame(height: 64).padding(.top, 8)
            }
            HStack {
                Text(tr("Since you started", "منذ بدأت")).foregroundStyle(Theme.ink2)
                Spacer()
                Text("\(Fmt.money(l.gain, decimals: 0, sign: true)) · \(Fmt.pct(l.gainPct))").foregroundStyle(Theme.change(l.gain)).bold()
            }
            .font(.rounded(13, .medium))
            .padding(.top, 4)
        }
        .card(padding: 18)
    }
}

/// Round shortcuts under the balance, like a banking app's Add / Move / More.
struct QuickActions: View {
    @EnvironmentObject var model: AppModel
    @Binding var lesson: Lesson?
    var body: some View {
        HStack(spacing: 0) {
            action("arrow.left.arrow.right", tr("Trade", "تداول"), Theme.violet) { model.selectedTab = 2 }
            action("play.fill", tr("Lesson", "درس"), Theme.mint) { lesson = model.nextLesson }
            action("chart.pie.fill", tr("My mix", "توزيعي"), Theme.sky) { model.selectedTab = 3 }
            action("trophy.fill", tr("Badges", "شارات"), Theme.sun) { model.selectedTab = 4 }
        }
    }

    private func action(_ symbol: String, _ title: String, _ color: Color, _ run: @escaping () -> Void) -> some View {
        Button { Haptics.tap(); run() } label: {
            VStack(spacing: 7) {
                Circle().fill(Theme.card)
                    .frame(width: 54, height: 54)
                    .overlay(Circle().fill(Theme.tint(color, 0.14)))
                    .overlay(Image(systemName: symbol).font(.system(size: 19, weight: .semibold)).foregroundStyle(color))
                Text(title).font(.rounded(12, .semibold)).foregroundStyle(Theme.ink)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

/// Three pastel tiles: streak, today's XP and badges.
struct StatTilesRow: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        HStack(spacing: 10) {
            tile("🔥", "\(model.currentStreak)", tr("day streak", "أيام متتالية"), Theme.tangerine)
            tile("⭐️", "\(model.xpToday)",
                 model.goalProgress >= 1 ? tr("XP · goal done", "نقطة · تم الهدف") : tr("of \(model.state.settings.dailyGoal) XP goal", "من هدف \(model.state.settings.dailyGoal)"),
                 Theme.violet)
            tile("🏅", "\(model.state.badges.count)", tr("badges", "شارات"), Theme.mint)
        }
    }

    private func tile(_ emoji: String, _ value: String, _ label: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(emoji).font(.system(size: 22))
            Text(value).font(.rounded(20, .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.rounded(12, .medium)).foregroundStyle(Theme.ink2).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.tint(color, 0.10), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct MorningBrief: View {
    @EnvironmentObject var model: AppModel
    @Binding var company: Company?
    var body: some View {
        let items = Array(model.brief().prefix(3))
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(tr("Morning brief", "موجز الصباح")).font(.rounded(19, .bold)).foregroundStyle(Theme.ink)
                Spacer()
                Text(tr("Why prices moved", "لماذا تحرّكت الأسعار")).font(.small).foregroundStyle(Theme.ink3)
            }
            .padding(.top, 6)
            VStack(spacing: 14) {
                ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                    Button {
                        if let t = item.ticker { company = Market.company(t) }
                    } label: {
                        NewsRow(item: item, expanded: i == 0)
                    }
                    .buttonStyle(.plain)
                    if i < items.count - 1 { Divider().overlay(Theme.line) }
                }
            }
            .card()
        }
    }
}

struct ContinueLearning: View {
    @EnvironmentObject var model: AppModel
    @Binding var lesson: Lesson?
    var body: some View {
        if let next = model.nextLesson, let ch = Curriculum.chapter(of: next.id) {
            let done = ch.lessons.filter { model.isDone($0.id) }.count
            Button { Haptics.tap(); lesson = next } label: {
                HStack(spacing: 14) {
                    IconTile(symbol: next.symbol, color: ch.color, size: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tr("Up next · Chapter \(ch.id)", "التالي · الفصل \(ch.id)")).font(.rounded(12, .semibold)).foregroundStyle(ch.color)
                        Text(next.title.s).font(.h3).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                        HStack(spacing: 8) {
                            ProgressBar(progress: Double(done) / Double(max(1, ch.lessons.count)), color: ch.color, height: 6)
                            Text(tr("3 min", "٣ د")).font(.rounded(12, .medium)).foregroundStyle(Theme.ink3)
                        }
                    }
                    Image(systemName: "play.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(ch.color, in: Circle())
                }
                .card()
            }
            .buttonStyle(.plain)
        } else {
            Label(tr("You finished every chapter! 🎓", "أنهيت كل الفصول! 🎓"), systemImage: "graduationcap.fill")
                .font(.h3).foregroundStyle(Theme.ink).card()
        }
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
                    }.buttonStyle(BigButton(color: Theme.up, filled: false))
                    Button { model.predict(c.ticker, up: false) } label: {
                        Label(tr("Down", "هبوط"), systemImage: "arrow.down")
                    }.buttonStyle(BigButton(color: Theme.down, filled: false))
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
