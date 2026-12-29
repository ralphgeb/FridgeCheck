import SwiftUI
import CoreLocation

// MARK: - Health numbers

enum Health {
    /// Steps for a distance (average stride ≈ 76 cm).
    static func steps(_ meters: Double) -> Int { Int((meters / 0.76).rounded()) }
    /// Rough calories for walking (≈ 4 kcal a minute at a city pace for an average adult).
    static func kcal(minutes: Int) -> Int { Int((Double(minutes) * 4 * (Prefs.pace == .fast ? 1.25 : Prefs.pace == .slow ? 0.8 : 1)).rounded()) }
    static let dailyStepGoal = 10_000
}

extension Planner {
    /// A car isn't something TfL routes, so this is an estimate: streets ~40 % longer than a straight line at
    /// London's average traffic speed (~16 km/h), plus a few minutes to park.
    static func carMinutes(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Int {
        Int((a.distance(to: b) * 1.4 / (16_000.0 / 60) + 4).rounded())
    }
}

// MARK: - How else you could go

/// Three ways to make the same trip: car, the fastest public transport, and Longway.
/// Each bar is the whole trip; its vermilion part is the time on foot.
struct JourneyCompare: View {
    let plan: Plan
    let fastest: Plan?
    let carMinutes: Int

    struct Row: Identifiable {
        let id = UUID()
        let icon: String, title: String, total: Int, walk: Int, steps: Int, highlight: Bool
    }

    var rows: [Row] {
        var r = [Row(icon: "car.fill", title: "By car", total: carMinutes, walk: 0, steps: 0, highlight: false)]
        if let f = fastest {
            r.append(Row(icon: "tram.fill", title: "Fastest", total: f.totalMinutes, walk: f.walkMinutes, steps: Health.steps(f.walkMeters), highlight: false))
        }
        r.append(Row(icon: "figure.walk", title: "Longway", total: plan.totalMinutes, walk: plan.walkMinutes, steps: Health.steps(plan.walkMeters), highlight: true))
        return r
    }

    var body: some View {
        let top = Double(rows.map(\.total).max() ?? 1)
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("Same trip, three ways")
            ForEach(rows) { row in
                HStack(spacing: 10) {
                    Image(systemName: row.icon).font(.system(size: 14, weight: .semibold))
                        .frame(width: 30, height: 30)
                        .background(row.highlight ? Theme.walk : Theme.paper, in: Circle())
                        .foregroundStyle(row.highlight ? .white : Theme.ink)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(row.title).font(.subheadline.weight(row.highlight ? .bold : .semibold))
                            Spacer()
                            Text(row.steps > 0 ? "\(row.steps.formatted()) steps" : "0 steps")
                                .font(.caption.weight(.semibold)).foregroundStyle(row.highlight ? Theme.walk : Theme.muted)
                        }
                        GeometryReader { g in
                            let w = g.size.width * Double(row.total) / top
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.ink.opacity(row.highlight ? 0.85 : 0.18)).frame(width: max(8, w))
                                Capsule().fill(Theme.walk).frame(width: row.total > 0 ? max(row.walk > 0 ? 8 : 0, w * Double(row.walk) / Double(row.total)) : 0)
                            }
                        }
                        .frame(height: 10)
                        Text(row.icon == "car.fill" ? "≈ \(minutesText(row.total)), sitting in traffic"
                             : "\(minutesText(row.total)) · \(minutesText(row.walk)) on foot")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

extension Plan {
    var totalMinutes: Int { max(1, Int((arrival.timeIntervalSince(leaveBy) / 60).rounded())) }
}

// MARK: - Steps ring

/// Today's steps against a 10,000 goal, Apple-ring style but in Longway's colours.
struct StepsRing: View {
    let steps: Int
    var goal = Health.dailyStepGoal
    var body: some View {
        let f = min(1, Double(steps) / Double(goal))
        ZStack {
            Circle().stroke(Theme.walkSoft, lineWidth: 12)
            Circle().trim(from: 0, to: f).stroke(Theme.walk, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text(steps.formatted()).font(Theme.serif(20, .bold)).monospacedDigit()
                Text("of \(goal.formatted())").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(steps) of \(goal) steps")
    }
}

// MARK: - Landmark progress

/// Your bonus distance against the landmark ladder: the last one you passed, and how far to the next.
struct LandmarkProgress: View {
    let meters: Double
    var body: some View {
        let prog = Landmark.progress(meters)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                LandmarkArt(id: (prog.next ?? prog.passed ?? Landmark.ladder[0]).id).frame(width: 74, height: 74)
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow(prog.next == nil ? "You've done them all" : "Next landmark")
                    Text(prog.next?.name ?? "Land's End to John o' Groats").font(Theme.serif(20, .semibold))
                    if let n = prog.next {
                        Text("\(Planner.km(n.meters - meters)) to go").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                }
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.walkSoft)
                    Capsule().fill(Theme.walk).frame(width: max(10, g.size.width * prog.fraction))
                }
            }
            .frame(height: 12)
            // the ladder: every landmark, ticked when passed
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Landmark.ladder) { l in
                        let done = meters >= l.meters
                        VStack(spacing: 5) {
                            LandmarkArt(id: l.id).frame(width: 52, height: 52)
                                .saturation(done ? 1 : 0).opacity(done ? 1 : 0.45)
                                .overlay(alignment: .bottomTrailing) {
                                    if done {
                                        Image(systemName: "checkmark.circle.fill").font(.system(size: 16)).foregroundStyle(Theme.park)
                                            .background(Circle().fill(.white))
                                    }
                                }
                            Text(l.name).font(.system(size: 10, weight: .semibold)).foregroundStyle(done ? Theme.ink : Theme.muted)
                                .lineLimit(2).multilineTextAlignment(.center).frame(width: 64)
                        }
                    }
                }
            }
        }
    }
}
