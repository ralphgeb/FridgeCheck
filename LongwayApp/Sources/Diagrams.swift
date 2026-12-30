import SwiftUI
import CoreLocation

// MARK: - Health numbers

enum Health {
    /// Steps for a distance (average stride ≈ 76 cm).
    static func steps(_ meters: Double) -> Int { Int((meters / 0.76).rounded()) }
    /// Rough calories for walking (≈ 4 kcal a minute at a city pace for an average adult).
    static func kcal(minutes: Int) -> Int { Int((Double(minutes) * 4 * (Prefs.pace == .fast ? 1.25 : Prefs.pace == .slow ? 0.8 : 1)).rounded()) }
    static var dailyStepGoal: Int { Prefs.stepGoal }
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
            r.append(Row(icon: "tram.fill", title: "Quickest", total: f.totalMinutes, walk: f.walkMinutes, steps: Health.steps(f.walkMeters), highlight: false))
        }
        r.append(Row(icon: "figure.walk", title: "Amble", total: plan.totalMinutes, walk: plan.walkMinutes, steps: Health.steps(plan.walkMeters), highlight: true))
        return r
    }

    var body: some View {
        let top = Double(rows.map(\.total).max() ?? 1)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Eyebrow("Same trip, three ways")
                Spacer()
                legend(Theme.walk, "walking")
                legend(Self.ride, "riding")
            }
            ForEach(rows) { row in
                HStack(spacing: 10) {
                    Image(systemName: row.icon).font(.system(size: 14, weight: .bold))
                        .frame(width: 34, height: 34)
                        .background(row.highlight ? Theme.walk : Theme.paper, in: Circle())
                        .foregroundStyle(row.highlight ? .white : Theme.ink)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(row.title).font(.system(size: 15, weight: row.highlight ? .heavy : .bold, design: .rounded))
                            Spacer()
                            Text(minutesText(row.total)).font(.system(size: 15, weight: .heavy, design: .rounded).monospacedDigit())
                        }
                        GeometryReader { g in
                            let w = max(14, g.size.width * Double(row.total) / top)
                            let walkW = row.total > 0 ? w * Double(row.walk) / Double(row.total) : 0
                            HStack(spacing: 2) {
                                if row.walk > 0 { RoundedRectangle(cornerRadius: 5).fill(Theme.walk).frame(width: max(6, walkW)) }
                                if row.walk < row.total {
                                    RoundedRectangle(cornerRadius: 5).fill(row.icon == "car.fill" ? Self.car : Self.ride)
                                        .frame(width: max(6, w - walkW - 2))
                                }
                            }
                        }
                        .frame(height: 12)
                        Text(row.icon == "car.fill" ? "No walking, about \(minutesText(row.total)) in traffic"
                             : "\(minutesText(row.walk)) walking · \(row.steps.formatted()) steps")
                            .font(.caption.weight(.medium)).foregroundStyle(row.highlight ? Theme.walkDeep : Theme.muted)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    static let ride = Color(hex: 0x3D6FD8), car = Color(hex: 0x9AA3AE)

    private func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 3).fill(c).frame(width: 10, height: 10)
            Text(t).font(.caption2.weight(.bold)).foregroundStyle(Theme.muted)
        }
    }
}

extension Plan {
    var totalMinutes: Int { max(1, Int((arrival.timeIntervalSince(leaveBy) / 60).rounded())) }
}

// MARK: - Steps orb

/// Today's steps as a glowing sun: it fills in warmer as you get closer to 10,000.
struct StepsOrb: View {
    let steps: Int
    var goal = Health.dailyStepGoal
    @State private var glow = false
    var body: some View {
        let f = min(1, Double(steps) / Double(goal))
        ZStack {
            Circle().fill(RadialGradient(colors: [Theme.sun.opacity(0.35), .clear], center: .center, startRadius: 40, endRadius: 170))
                .scaleEffect(glow ? 1.06 : 0.96)
            Circle().fill(RadialGradient(colors: [Color(hex: 0xFFD27A), Theme.sun, Theme.walk], center: .init(x: 0.4, y: 0.35), startRadius: 4, endRadius: 150))
                .padding(26)
                .saturation(0.35 + 0.65 * f)
            Circle().trim(from: 0, to: f).stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90)).padding(40)
            VStack(spacing: 2) {
                Image(systemName: "shoeprints.fill").font(.system(size: 26, weight: .bold)).foregroundStyle(Theme.walkDeep.opacity(0.85))
                Text(steps.formatted()).font(Theme.display(50, .heavy)).monospacedDigit().foregroundStyle(Theme.walkDeep)
                Text(steps >= goal ? "Goal done!" : "of \(goal.formatted()) steps").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.walkDeep.opacity(0.8))
            }
        }
        .onAppear { withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { glow = true } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(steps) of \(goal) steps today")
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
                    Text(prog.next?.name ?? "Land's End to John o' Groats").font(Theme.display(20, .semibold))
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
