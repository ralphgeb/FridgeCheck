import SwiftUI
import Charts

struct ProfileView: View {
    @EnvironmentObject var model: AppModel
    @State private var settings = false
    @State private var badge: Badge?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    stats
                    weekChart
                    trophies
                    badges
                    ClassCard()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
                .readable()
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(tr("Me", "أنا"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { settings = true } label: { Image(systemName: "gearshape.fill").foregroundStyle(Theme.ink2) }
                }
            }
            .sheet(isPresented: $settings) { SettingsView() }
            .onAppear { if ProcessInfo.processInfo.arguments.contains("-namiSettings") { settings = true } }
            .sheet(item: $badge) { b in BadgeDetail(badge: b).presentationDetents([.height(380)]) }
        }
    }

    private var header: some View {
        let p = Levels.progress(model.state.totalXP)
        return VStack(spacing: 12) {
            Avatar(emoji: model.state.profile.emoji, color: ProfileColors.color(model.state.profile.color), size: 96)
            Text(model.state.profile.name.isEmpty ? tr("Investor", "مستثمر") : model.state.profile.name).font(.big).foregroundStyle(Theme.ink)
            HStack(spacing: 8) {
                Chip(text: tr("Level \(p.level)", "المستوى \(p.level)"), symbol: "star.fill", color: Theme.violet, filled: true)
                Chip(text: Levels.title(p.level).s, color: Theme.violet)
                Chip(text: "\(model.state.totalXP) XP", symbol: "bolt.fill", color: Theme.sun)
            }
            ProgressBar(progress: Double(p.into) / Double(max(1, p.needed)), color: Theme.violet, height: 10)
            Text(tr("\(p.needed - p.into) XP to \(Levels.title(p.level + 1).s)", "\(p.needed - p.into) نقطة حتى \(Levels.title(p.level + 1).s)"))
                .font(.small).foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 20)
    }

    private var stats: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
            StatTile(value: "\(model.currentStreak)", label: tr("Day streak · best \(model.state.bestStreak)", "أيام متتالية · الأفضل \(model.state.bestStreak)"), symbol: "flame.fill", color: Theme.tangerine)
            StatTile(value: "\(model.lessonsDone)/\(Curriculum.allLessons.count)", label: tr("Lessons done", "دروس مكتملة"), symbol: "book.fill", color: Theme.violet)
            StatTile(value: Fmt.pct(model.accuracy, sign: false, decimals: 0), label: tr("Right first time", "صحيح من أول مرة"), symbol: "scope", color: Theme.up)
            StatTile(value: "\(model.correctPredictions)/\(model.resolvedPredictions)", label: tr("Predictions right", "توقعات صحيحة"), symbol: "sparkles", color: Theme.indigo)
            StatTile(value: "\(model.state.freezes)", label: tr("Streak freezes", "حماية السلسلة"), symbol: "snowflake", color: Theme.sky)
            StatTile(value: "\(model.state.badges.count)", label: tr("Badges and trophies", "شارات وكؤوس"), symbol: "medal.fill", color: Theme.sun)
        }
    }

    private var weekChart: some View {
        let days = (0..<7).reversed().map { model.today - $0 }
        let goal = model.state.settings.dailyGoal
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(tr("This week", "هذا الأسبوع")).font(.h3).foregroundStyle(Theme.ink)
                Spacer()
                Text("\(days.reduce(0) { $0 + (model.state.xpByDay[$1] ?? 0) }) XP").font(.rounded(14, .bold)).foregroundStyle(Theme.violet)
            }
            Chart {
                ForEach(days, id: \.self) { d in
                    let xp = model.state.xpByDay[d] ?? 0
                    BarMark(x: .value("Day", Fmt.date(MarketEngine.shared.date(of: d), "EEE")), y: .value("XP", xp))
                        .foregroundStyle(xp >= goal ? Theme.violet : Theme.violet.opacity(0.4))
                        .cornerRadius(6)
                }
                RuleMark(y: .value("Goal", goal))
                    .foregroundStyle(Theme.sun)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
            }
            .chartYAxis(.hidden)
            .frame(height: 130)
            .environment(\.layoutDirection, .leftToRight)
        }
        .card()
    }

    private var trophies: some View {
        let list = Badges.all.filter { $0.kind == .trophy }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(tr("Trophy shelf", "رف الكؤوس")).font(.h3).foregroundStyle(Theme.ink)
                Spacer()
                Text("\(list.filter { model.has($0.id) }.count)/\(list.count)").font(.small).foregroundStyle(Theme.ink2)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(list) { b in
                        Button { badge = b } label: {
                            VStack(spacing: 8) {
                                BadgeMedal(badge: b, earned: model.has(b.id), size: 70)
                                Text(b.title.s).font(.rounded(11, .semibold)).foregroundStyle(Theme.ink2)
                                    .multilineTextAlignment(.center).frame(width: 82).lineLimit(2)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 6)
            }
            Rectangle().fill(LinearGradient(colors: [Theme.tangerine.opacity(0.5), Theme.tangerine.opacity(0.2)], startPoint: .top, endPoint: .bottom))
                .frame(height: 8).clipShape(Capsule())
        }
        .card()
    }

    private var badges: some View {
        let list = Badges.all.filter { $0.kind == .badge }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(tr("Badges", "الشارات")).font(.h3).foregroundStyle(Theme.ink)
                Spacer()
                Text("\(list.filter { model.has($0.id) }.count)/\(list.count)").font(.small).foregroundStyle(Theme.ink2)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 10)], spacing: 16) {
                ForEach(list) { b in
                    Button { badge = b } label: {
                        VStack(spacing: 6) {
                            BadgeMedal(badge: b, earned: model.has(b.id), size: 62)
                            Text(b.title.s).font(.rounded(11, .semibold)).foregroundStyle(model.has(b.id) ? Theme.ink : Theme.ink3)
                                .multilineTextAlignment(.center).lineLimit(2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }
}

extension Badge: Equatable { static func == (a: Badge, b: Badge) -> Bool { a.id == b.id } }

struct BadgeDetail: View {
    @EnvironmentObject var model: AppModel
    let badge: Badge
    var body: some View {
        let earned = model.has(badge.id)
        VStack(spacing: 14) {
            BadgeMedal(badge: badge, earned: earned, size: 110).padding(.top, 26)
            Text(badge.title.s).font(.big).foregroundStyle(Theme.ink)
            Text(badge.how.s).font(.body2).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
            if let d = model.state.badges[badge.id] {
                Chip(text: tr("Earned \(Fmt.date(d, "d MMM yyyy"))", "حصلت عليها \(Fmt.date(d, "d MMM yyyy"))"), symbol: "checkmark.seal.fill", color: Theme.up)
            } else {
                Chip(text: tr("Not yet: you can do it!", "ليس بعد: تستطيع ذلك!"), symbol: "lock.fill", color: Theme.ink2)
            }
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
