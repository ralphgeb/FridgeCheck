import SwiftUI

// MARK: - Walks

struct WalksView: View {
    var wide: Bool
    @ObservedObject private var log = WalkLog.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Eyebrow("Your walks")
                let week = log.thisWeek
                let minutes = week.reduce(0) { $0 + $1.walkMinutes }
                let extra = week.reduce(0) { $0 + $1.extraMinutes }
                let meters = week.reduce(0) { $0 + $1.meters }
                VStack(alignment: .leading, spacing: 4) {
                    Text(minutes == 0 ? "No walks yet\nthis week." : "\(hoursText(minutes))\non foot this week.")
                        .font(Theme.serif(34, .semibold)).fixedSize(horizontal: false, vertical: true)
                    if minutes > 0 {
                        Text("\(hoursText(extra)) more than the fastest routes would have walked you.")
                            .font(Theme.serif(17, .regular)).foregroundStyle(Theme.walk)
                    }
                }
                if minutes > 0 {
                    HStack(spacing: 0) {
                        stat("\(week.count)", "Walks")
                        Rectangle().fill(Theme.line).frame(width: 0.5, height: 34)
                        stat(Planner.km(meters), "Distance")
                        Rectangle().fill(Theme.line).frame(width: 0.5, height: 34)
                        stat(Int(meters / 0.76).formatted(), "Steps")
                    }
                    .padding(.vertical, 12)
                    .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 0.5) }
                    .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 0.5) }
                    WeekBars(walks: week)
                }

                if log.walks.isEmpty {
                    Text("Plan a walk and tap Start walking. Every long way you take shows up here.")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        Eyebrow("Recent").padding(.bottom, 6)
                        ForEach(log.walks.prefix(30)) { w in
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(w.from) → \(w.to)").font(.subheadline.weight(.semibold)).lineLimit(1)
                                    Text(w.date.formatted(.dateTime.weekday(.wide).hour().minute())).font(.caption).foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(w.walkMinutes) min").font(Theme.serif(17, .semibold)).foregroundStyle(Theme.walk)
                                    if w.extraMinutes > 0 { Text("+\(w.extraMinutes) extra").font(.caption).foregroundStyle(Theme.muted) }
                                }
                            }
                            .padding(.vertical, 12)
                            .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 0.5) }
                        }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: wide ? 620 : .infinity, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper.ignoresSafeArea())
    }

    private func stat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(v).font(Theme.serif(20, .semibold)).monospacedDigit()
            Eyebrow(l)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 12)
    }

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
