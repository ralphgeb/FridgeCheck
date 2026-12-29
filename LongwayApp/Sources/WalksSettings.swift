import SwiftUI

// MARK: - Progress

/// The fun part: everything your long ways add up to, against landmarks, plus steps and the week.
struct ProgressScreen: View {
    var wide: Bool
    @ObservedObject private var log = WalkLog.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if log.walks.isEmpty {
                    empty
                } else {
                    counter
                    LandmarkProgress(meters: log.bonusMeters)
                        .padding(18).background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
                    today
                    week
                    recent
                }
            }
            .padding(22)
            .frame(maxWidth: wide ? 640 : .infinity, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper.ignoresSafeArea())
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 18) {
            Eyebrow("Your progress")
            Text("Your long ways\nstart here.").font(Theme.serif(34, .semibold))
            FoxSays(mood: .sleepy, text: "Plan a walk and tap Start walking. I'll count every extra step you take.", size: 80)
            LandmarkProgress(meters: 0).padding(18).background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
        }
    }

    /// The big number: bonus distance, and what it's as long as.
    private var counter: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Eyebrow("Bonus distance, all time")
                Spacer()
                if log.streak > 0 {
                    Label("\(log.streak)-day streak", systemImage: "flame.fill").font(.caption.weight(.bold)).foregroundStyle(Theme.walk)
                        .padding(.horizontal, 10).padding(.vertical, 5).background(Theme.walkSoft, in: Capsule())
                }
            }
            Text(Planner.km(log.bonusMeters)).font(Theme.serif(64, .bold)).foregroundStyle(Theme.walk).monospacedDigit()
                .padding(.top, -6)
            Text("walked on top of the fastest routes, just by going the long way.")
                .font(Theme.serif(17, .regular)).fixedSize(horizontal: false, vertical: true)
            if let (l, n) = Landmark.comparison(log.bonusMeters) {
                HStack(spacing: 12) {
                    LandmarkArt(id: l.id).frame(width: 56, height: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(n >= 1.05 ? "That's \(times(n)) × \(l.name)" : "That's \(Int(n * 100)) % of \(l.phrase)")
                            .font(.headline)
                        Text(n >= 1.05 ? "\(l.phrase.prefix(1).uppercased() + l.phrase.dropFirst()) is \(Planner.km(l.meters))." : "Keep going!")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.walkSoft.opacity(0.6), in: RoundedRectangle(cornerRadius: 18))
            }
        }
    }

    private var today: some View {
        HStack(spacing: 18) {
            StepsRing(steps: log.stepsToday).frame(width: 104, height: 104)
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow("Today")
                let left = max(0, Health.dailyStepGoal - log.stepsToday)
                Text(left == 0 ? "10,000 steps. Goal done!" : "\(left.formatted()) steps to your 10,000")
                    .font(.headline).fixedSize(horizontal: false, vertical: true)
                Text("From the walks you started in Longway.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
    }

    private var week: some View {
        let w = log.thisWeek
        let minutes = w.reduce(0) { $0 + $1.walkMinutes }
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow("This week")
                Spacer()
                Text("\(hoursText(minutes)) on foot · \(Health.kcal(minutes: minutes)) kcal").font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
            }
            WeekBars(walks: w)
        }
        .padding(18)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Eyebrow("Recent walks").padding(.bottom, 6)
            ForEach(log.walks.prefix(30)) { w in
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(w.from) → \(w.to)").font(.subheadline.weight(.semibold)).lineLimit(1)
                        Text(w.date.formatted(.dateTime.weekday(.wide).hour().minute())).font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(w.walkMinutes) min").font(Theme.serif(17, .semibold)).foregroundStyle(Theme.walk)
                        if w.bonusMeters > 0 { Text("+\(Planner.km(w.bonusMeters)) bonus").font(.caption).foregroundStyle(Theme.muted) }
                    }
                }
                .padding(.vertical, 12)
                .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 0.5) }
            }
        }
    }

    private func times(_ n: Double) -> String { n < 10 ? String(format: "%.1f", n) : "\(Int(n.rounded()))" }
    private func hoursText(_ m: Int) -> String { m < 60 ? "\(m) min" : "\(m / 60) h \(m % 60) min" }
}

/// Minutes walked each day this week, Monday to Sunday.
struct WeekBars: View {
    let walks: [WalkRecord]
    var body: some View {
        let cal = Calendar(identifier: .iso8601)
        let start = cal.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        let days = (0..<7).map { d -> Int in
            let day = cal.date(byAdding: .day, value: d, to: start)!
            return walks.filter { cal.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.walkMinutes }
        }
        let top = max(days.max() ?? 1, 30)
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(0..<7, id: \.self) { i in
                VStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(days[i] > 0 ? Theme.walk : Theme.line)
                        .frame(height: max(4, 90 * CGFloat(days[i]) / CGFloat(top)))
                    Text(["M", "T", "W", "T", "F", "S", "S"][i]).font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 112, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Minutes walked each day this week")
    }
}

// MARK: - Settings

struct SettingsView: View {
    var wide: Bool
    @AppStorage(Prefs.paceKey) private var pace = Prefs.Pace.average.rawValue
    @AppStorage(Prefs.spareKey) private var spare = 3
    @AppStorage(Prefs.busKey) private var buses = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                Eyebrow("Settings")
                Text("How you like\nto walk.").font(Theme.serif(34, .semibold)).fixedSize(horizontal: false, vertical: true)

                section("Your pace", note: Prefs.Pace(rawValue: pace)?.note ?? "") {
                    Picker("Pace", selection: $pace) {
                        ForEach(Prefs.Pace.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }
                section("Minutes to spare", note: "Longway plans to get you there this early, in case a train or bus runs late.") {
                    Picker("Minutes to spare", selection: $spare) {
                        ForEach([0, 2, 3, 5, 10], id: \.self) { Text("\($0) min").tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                section("Buses", note: "Turn off to hop on only the Tube, trains and trams.") {
                    Toggle("Use buses", isOn: $buses).tint(Theme.walk)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow("About")
                    Text("Longway finds the route that walks the most and still gets you there on time. London only for now. Journey times from Transport for London; maps by Google.")
                        .font(.footnote).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                    Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))")
                        .font(.caption).foregroundStyle(Theme.faint)
                }
            }
            .padding(24)
            .frame(maxWidth: wide ? 620 : .infinity, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper.ignoresSafeArea())
    }

    private func section<C: View>(_ title: String, note: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            content()
            Text(note).font(.caption).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 18)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 0.5) }
    }
}
