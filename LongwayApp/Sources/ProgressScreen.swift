import SwiftUI
import Charts

/// The fun part: everything your long ways add up to.
/// Big white cards on soft grey, each one a sentence, a big number and a picture.
struct ProgressScreen: View {
    var wide: Bool
    @Environment(\.tabBarSpace) private var tabBarSpace
    @ObservedObject private var log = WalkLog.shared
    @State private var article: Article?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if log.walks.isEmpty {
                        emptyCard
                    } else {
                        columns
                    }
                    Color.clear.frame(height: tabBarSpace + 8).id("bottom")
                }
                .padding(.horizontal, 18)
                .frame(maxWidth: wide ? 980 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .onAppear {
                if Demo.scrollToBottom { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("bottom", anchor: .bottom) } }
            }
        }
        .background(Theme.paper.ignoresSafeArea())
        .sheet(item: $article) { ArticleView(article: $0) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Your long ways").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.muted)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(Date().formatted(.dateTime.month(.wide))).foregroundStyle(Theme.ink)
                Text(Date().formatted(.dateTime.year())).foregroundStyle(Theme.faint)
            }
            .font(Theme.display(36, .heavy))
        }
        .padding(.top, 12).padding(.horizontal, 4)
    }

    /// On the opened Duo held sideways the cards stand in two columns.
    @ViewBuilder private var columns: some View {
        if wide {
            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 16) { bonusCard; landmarkCard; tilesGrid }
                VStack(spacing: 16) { stepsCard; weekCard; insightsCard; recentCard }
            }
        } else {
            bonusCard; stepsCard; landmarkCard; tilesGrid; weekCard; insightsCard; recentCard
        }
    }

    // MARK: Cards

    private var emptyCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                Eyebrow("Bonus distance")
                Text("Your long ways start here. Plan a walk, tap Start walking, and I'll count every extra step.")
                    .font(.system(size: 19)).fixedSize(horizontal: false, vertical: true)
                HStack {
                    BigNumber(value: "0", unit: "km", size: 64, color: Theme.faint)
                    Spacer()
                    Fox(mood: .sleepy).frame(width: 110, height: 110)
                }
                LandmarkProgress(meters: 0)
            }
        }
    }

    private var bonusCard: some View {
        Card(padding: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow("Bonus distance")
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Going the long way added").font(.system(size: 19))
                        BigNumber(value: kmNumber(log.bonusMeters), unit: "km", size: 70)
                        Text(lastWeekLine).font(.system(size: 15)).foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                    Fox(mood: .walking).frame(width: 112, height: 112).offset(y: -8)
                }
            }
            .padding(22)
            BonusChart(walks: log.walks)
                .frame(height: 150)
                .padding(.bottom, 14)
        }
    }

    private var landmarkCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                Eyebrow("Landmarks")
                if let c = Landmark.comparison(log.bonusMeters) {
                    let (l, n) = c
                    HStack(spacing: 14) {
                        LandmarkArt(id: l.id).frame(width: 84, height: 84)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("That's as far as").font(.system(size: 16)).foregroundStyle(Theme.muted)
                            Text(n >= 1.05 ? "\(times(n)) × \(l.name)" : "\(Int(n * 100)) % of \(l.name)")
                                .font(Theme.display(26, .heavy)).fixedSize(horizontal: false, vertical: true)
                            Text("\(l.phrase.prefix(1).uppercased() + l.phrase.dropFirst()) is \(Planner.km(l.meters)).")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                }
                Rectangle().fill(Theme.line).frame(height: 1)
                LandmarkProgress(meters: log.bonusMeters)
            }
        }
    }

    private var stepsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow("Steps today")
                Text(stepsLine).font(.system(size: 19)).fixedSize(horizontal: false, vertical: true)
                StepsOrb(steps: log.stepsToday).frame(height: 280).frame(maxWidth: .infinity)
            }
        }
    }

    private var tilesGrid: some View {
        let week = log.thisWeek
        let minutes = week.reduce(0) { $0 + $1.walkMinutes }
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            StatTile(title: "On foot this week", value: hoursValue(minutes), unit: hoursUnit(minutes), icon: "figure.walk", tint: Theme.walk, highlight: true)
            StatTile(title: "Calories", value: "\(Health.kcal(minutes: minutes))", unit: "kcal", icon: "flame.fill", tint: Theme.walk)
            StatTile(title: "Streak", value: "\(log.streak)", unit: log.streak == 1 ? "day" : "days", icon: "bolt.heart.fill", tint: Theme.park)
            StatTile(title: "Walked in total", value: kmNumber(log.totalMeters), unit: "km", icon: "map.fill", tint: Color(hex: 0x4C8BD9))
        }
    }

    private var weekCard: some View {
        let w = log.thisWeek
        return Card {
            VStack(alignment: .leading, spacing: 14) {
                Eyebrow("This week")
                Text("You walked on \(Set(w.map { Calendar.current.startOfDay(for: $0.date) }).count) of 7 days").font(.system(size: 19))
                WeekBars(walks: w)
            }
        }
    }

    private var insightsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Good to know").font(.system(size: 20, weight: .bold))
                Spacer()
            }
            .padding(.horizontal, 4).padding(.top, 6)
            Text("Small reads about walking, and why the long way is worth it.")
                .font(.system(size: 15)).foregroundStyle(Theme.muted).padding(.horizontal, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Article.all) { a in
                        Button { article = a } label: { InsightCard(article: a) }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2).padding(.vertical, 4)
            }
        }
    }

    private var recentCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow("Recent walks").padding(.bottom, 8)
                ForEach(Array(log.walks.prefix(8).enumerated()), id: \.element.id) { i, w in
                    HStack(spacing: 12) {
                        Image(systemName: "figure.walk").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 38, height: 38).background(Theme.sunset, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(w.from) → \(w.to)").font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text(w.date.formatted(.dateTime.weekday(.wide).hour().minute())).font(.caption).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(w.walkMinutes) min").font(Theme.display(17, .bold)).foregroundStyle(Theme.ink)
                            if w.bonusMeters > 0 { Text("+\(Planner.km(w.bonusMeters))").font(.caption.weight(.semibold)).foregroundStyle(Theme.walk) }
                        }
                    }
                    .padding(.vertical, 10)
                    if i < min(8, log.walks.count) - 1 { Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 50) }
                }
            }
        }
    }

    // MARK: Words

    private var lastWeekLine: String {
        let cal = Calendar.current
        let thisStart = cal.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        let lastStart = cal.date(byAdding: .day, value: -7, to: thisStart)!
        let last = log.walks.filter { $0.date >= lastStart && $0.date < thisStart }.reduce(0) { $0 + $1.bonusMeters }
        let this = log.thisWeek.reduce(0) { $0 + $1.bonusMeters }
        return "This week: +\(Planner.km(this)) · last week: +\(Planner.km(last))"
    }
    private var stepsLine: String {
        let s = log.stepsToday
        if s == 0 { return "No long walks yet today. Fancy one?" }
        if s >= Health.dailyStepGoal { return "Oh yes! You hit 10,000 steps on your long ways." }
        return "Your long ways got you \(Int(Double(s) / Double(Health.dailyStepGoal) * 100)) % of the way to 10,000."
    }
    private func kmNumber(_ m: Double) -> String { m < 10_000 ? String(format: "%.1f", m / 1000) : "\(Int((m / 1000).rounded()))" }
    private func times(_ n: Double) -> String { n < 10 ? String(format: "%.1f", n) : "\(Int(n.rounded()))" }
    private func hoursValue(_ m: Int) -> String { m < 60 ? "\(m)" : String(format: "%.1f", Double(m) / 60) }
    private func hoursUnit(_ m: Int) -> String { m < 60 ? "min" : "h" }
}

/// A small white square with a number, like the summary tiles in health apps.
struct StatTile: View {
    let title: String, value: String, unit: String, icon: String, tint: Color
    var highlight = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(highlight ? .white.opacity(0.85) : Theme.muted)
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 14, weight: .bold))
                    .foregroundStyle(highlight ? Theme.walk : tint)
                    .frame(width: 34, height: 34)
                    .background(highlight ? .white : tint.opacity(0.14), in: Circle())
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value).font(Theme.display(28, .heavy)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    Text(unit).font(Theme.display(14, .bold))
                }
                .foregroundStyle(highlight ? .white : Theme.ink)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(highlight ? AnyShapeStyle(Theme.sunset) : AnyShapeStyle(Theme.card), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(highlight ? 0.08 : 0.03), radius: 12, y: 4)
    }
}

/// Bonus distance building up over the last four weeks: a soft area that only ever climbs, with a dot per walk.
struct BonusChart: View {
    let walks: [WalkRecord]
    struct Point: Identifiable { let id = UUID(); let date: Date; let km: Double }

    var points: [Point] {
        let start = Calendar.current.date(byAdding: .day, value: -27, to: Calendar.current.startOfDay(for: Date()))!
        var total = walks.filter { $0.date < start }.reduce(0) { $0 + $1.bonusMeters }
        var out = [Point(date: start, km: total / 1000)]
        for w in walks.filter({ $0.date > start }).sorted(by: { $0.date < $1.date }) {
            total += w.bonusMeters
            out.append(Point(date: w.date, km: total / 1000))
        }
        out.append(Point(date: Date(), km: total / 1000))
        return out
    }

    var body: some View {
        let pts = points
        let lo = (pts.first?.km ?? 0) * 0.85
        Chart(pts) { p in
            AreaMark(x: .value("Day", p.date), y: .value("km", p.km))
                .interpolationMethod(.monotone)
                .foregroundStyle(LinearGradient(colors: [Theme.park.opacity(0.75), Theme.park.opacity(0.35)], startPoint: .top, endPoint: .bottom))
            LineMark(x: .value("Day", p.date), y: .value("km", p.km))
                .interpolationMethod(.monotone)
                .foregroundStyle(Theme.ink)
                .lineStyle(StrokeStyle(lineWidth: 2))
            PointMark(x: .value("Day", p.date), y: .value("km", p.km))
                .symbolSize(28)
                .foregroundStyle(Theme.ink)
        }
        .chartYScale(domain: lo...(max(lo + 0.5, (pts.last?.km ?? 1) * 1.05)))
        .chartYAxis(.hidden)
        .chartPlotStyle { $0.clipped() }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated)).foregroundStyle(Theme.muted)
            }
        }
        .padding(.horizontal, 6)
        .accessibilityLabel("Bonus distance over the last four weeks")
    }
}

/// Minutes walked each day this week, Monday to Sunday, as rounded bars with today highlighted.
struct WeekBars: View {
    let walks: [WalkRecord]
    var body: some View {
        let cal = Calendar(identifier: .iso8601)
        let start = cal.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        let todayIndex = cal.dateComponents([.day], from: start, to: Date()).day ?? 0
        let days = (0..<7).map { d -> Int in
            let day = cal.date(byAdding: .day, value: d, to: start)!
            return walks.filter { cal.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.walkMinutes }
        }
        let top = max(days.max() ?? 1, 30)
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(0..<7, id: \.self) { i in
                VStack(spacing: 8) {
                    if days[i] > 0 {
                        Text("\(days[i])").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(i == todayIndex ? Theme.walk : Theme.muted)
                    }
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(days[i] > 0 ? AnyShapeStyle(i == todayIndex ? Theme.sunset : LinearGradient(colors: [Theme.walk.opacity(0.55), Theme.walk.opacity(0.35)], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Theme.paper))
                        .frame(height: max(10, 110 * CGFloat(days[i]) / CGFloat(top)))
                    Text(i == todayIndex ? "Today" : ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][i])
                        .font(.system(size: 11, weight: i == todayIndex ? .bold : .medium))
                        .foregroundStyle(i == todayIndex ? Theme.ink : Theme.muted)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 150, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Minutes walked each day this week")
    }
}

// MARK: - Good to know

struct Article: Identifiable {
    let id: String
    let title: String
    let art: String           // a landmark drawing, or a fox mood
    let tint: Color
    let body: [String]

    static let all: [Article] = [
        .init(id: "ten", title: "Is 10,000 steps\nthe magic number?", art: "fox-walk", tint: Theme.lilac, body: [
            "The 10,000 figure started as a 1960s Japanese pedometer slogan, not a medical rule.",
            "Large studies since then found the biggest health gains come from simply moving more than you do now. For many people the benefit keeps growing up to roughly 7,000 to 10,000 steps a day, then levels off.",
            "So treat 10,000 as a friendly target, not a pass mark. A long way to work that adds 3,000 steps is a real win.",
        ]),
        .init(id: "brisk", title: "A brisk ten\nminutes counts", art: "fox-cheer", tint: Theme.butter, body: [
            "Health guidance in the UK suggests about 150 minutes of moderate activity a week. Brisk walking counts: you can talk, but you couldn't sing.",
            "Splitting that into short walks works too. Two ten-minute stretches a day already makes up most of it.",
            "Longway's live banner tells you when you're ahead, so you can slow down and enjoy it, or speed up for a brisker walk.",
        ]),
        .init(id: "parks", title: "Why greener\nstreets feel better", art: "park", tint: Theme.parkSoft, body: [
            "Walks through parks and tree-lined streets tend to leave people calmer than the same walk past busy traffic.",
            "London is one of the greenest big cities in the world, with thousands of parks and green spaces.",
            "A long way that crosses a park is often only a few minutes longer than the main road, and far nicer.",
        ]),
        .init(id: "bridge", title: "The Thames,\none bridge at a time", art: "towerbridge", tint: Theme.sky, body: [
            "Central London's bridges are close together. Walking across one instead of taking the Tube under the river often costs just a few minutes.",
            "Tower Bridge is about 244 metres long, which is roughly 320 steps.",
            "Longway counts every bridge you cross on foot towards your landmarks.",
        ]),
    ]
}

struct InsightCard: View {
    let article: Article
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                if article.art == "fox-walk" { Fox(mood: .walking) }
                else if article.art == "fox-cheer" { Fox(mood: .cheer) }
                else { LandmarkArt(id: article.art) }
            }
            .frame(width: 120, height: 120)
            .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
            Text(article.title).font(.system(size: 18, weight: .semibold)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(width: 210, height: 250, alignment: .topLeading)
        .background(article.tint, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
    }
}

struct ArticleView: View {
    let article: Article
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
                            .frame(width: 38, height: 38).background(.white.opacity(0.8), in: Circle())
                    }
                    .accessibilityLabel("Close")
                }
                ZStack {
                    if article.art == "fox-walk" { Fox(mood: .walking) }
                    else if article.art == "fox-cheer" { Fox(mood: .cheer) }
                    else { LandmarkArt(id: article.art) }
                }
                .frame(width: 180, height: 180).frame(maxWidth: .infinity)
                Text(article.title.replacingOccurrences(of: "\n", with: " ")).font(Theme.display(30, .heavy))
                ForEach(article.body, id: \.self) { p in
                    Text(p).font(.system(size: 18)).foregroundStyle(Theme.ink.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(24)
        }
        .background(article.tint.ignoresSafeArea())
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Settings

struct SettingsView: View {
    var wide: Bool
    @Environment(\.tabBarSpace) private var tabBarSpace
    @AppStorage(Prefs.paceKey) private var pace = Prefs.Pace.average.rawValue
    @AppStorage(Prefs.spareKey) private var spare = 3
    @AppStorage(Prefs.busKey) private var buses = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Settings").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.muted)
                    Text("How you like to walk").font(Theme.display(32, .heavy)).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 12).padding(.horizontal, 4)

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Eyebrow("Your pace")
                                Text(Prefs.Pace(rawValue: pace)?.note ?? "").font(.system(size: 19))
                            }
                            Spacer()
                            Fox(mood: pace == "fast" ? .walking : pace == "slow" ? .sleepy : .happy).frame(width: 70, height: 70)
                        }
                        Picker("Pace", selection: $pace) {
                            ForEach(Prefs.Pace.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Eyebrow("Minutes to spare")
                        Text("Arrive this early, in case a train or bus runs late.").font(.system(size: 17)).fixedSize(horizontal: false, vertical: true)
                        Picker("Minutes to spare", selection: $spare) {
                            ForEach([0, 2, 3, 5, 10], id: \.self) { Text("\($0) min").tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                Card {
                    Toggle(isOn: $buses) {
                        VStack(alignment: .leading, spacing: 3) {
                            Eyebrow("Buses")
                            Text("Hop on buses too").font(.system(size: 17))
                        }
                    }
                    .tint(Theme.walk)
                }
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            LogoMark().frame(width: 34, height: 34)
                            Text("Longway").font(Theme.display(20, .bold))
                        }
                        Text("Finds the route that walks the most and still gets you there on time. London only for now. Journey times from Transport for London; maps by Google; Amble the fox drawn in-house.")
                            .font(.footnote).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                        Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))")
                            .font(.caption).foregroundStyle(Theme.faint)
                    }
                }
                Color.clear.frame(height: tabBarSpace)
            }
            .padding(.horizontal, 18)
            .frame(maxWidth: wide ? 640 : .infinity)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper.ignoresSafeArea())
    }
}
