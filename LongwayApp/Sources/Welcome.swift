import SwiftUI

/// The first thing you see: what Amble does, then three quick questions (pace, step goal, location).
struct Welcome: View {
    @EnvironmentObject var model: AppModel
    @AppStorage(Prefs.introKey) private var seenIntro = false
    @AppStorage(Prefs.paceKey) private var pace = Prefs.Pace.average.rawValue
    @AppStorage(Prefs.goalKey) private var goal = 10_000
    @State private var step = 0

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            VStack(spacing: 0) {
                if step > 0 {
                    HStack(spacing: 6) {
                        ForEach(1..<5) { i in Capsule().fill(i <= step ? Theme.walk : Theme.line).frame(height: 4) }
                    }
                    .padding(.horizontal, 24).padding(.top, 14)
                }
                Group {
                    switch step {
                    case 0: landing
                    case 1: howItWorks
                    case 2: paceStep
                    case 3: goalStep
                    default: locationStep
                    }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                .id(step)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: step)
        .onAppear {   // screenshots: -intro N opens page N
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-intro"), a.count > i + 1, let n = Int(a[i + 1]) { step = n }
        }
    }

    // MARK: Pages

    private var landing: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)
            ZStack {
                Circle().fill(RadialGradient(colors: [Theme.sun.opacity(0.35), .clear], center: .center, startRadius: 10, endRadius: 190))
                    .frame(width: 360, height: 360)
                FootTrail().frame(width: 250, height: 260)
            }
            Text("Amble").font(Theme.display(54, .heavy)).foregroundStyle(Theme.ink).padding(.top, 4)
            Text("Walk more on the way.\nStill arrive on time.")
                .font(.system(size: 21, weight: .medium)).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center).padding(.top, 6)
            Spacer()
            primary("Get started") { step = 1 }
            Text("London only for now").font(.footnote).foregroundStyle(Theme.faint).padding(.top, 12).padding(.bottom, 8)
        }
        .padding(.horizontal, 24)
    }

    private var howItWorks: some View {
        page(title: "The long way,\nright on time", subtitle: "Amble finds how much of your trip you can walk, then hops you on the Tube or a bus for the rest.") {
            VStack(spacing: 12) {
                point("clock.fill", "Say where and by when", "King's Cross, by 9:00.")
                point("figure.walk", "Walk as much as fits", "Amble checks live TfL times so you're never late.")
                point("chart.bar.fill", "Watch it add up", "Steps, calories, and how far your long ways take you.")
            }
        } next: { step = 2 }
    }

    private var paceStep: some View {
        page(title: "How fast do\nyou walk?", subtitle: "Amble plans with your pace. You can change it any time in Settings.") {
            VStack(spacing: 10) {
                ForEach(Prefs.Pace.allCases) { p in
                    choice(on: pace == p.rawValue, title: p.title, detail: p.note,
                           icon: p == .slow ? "tortoise.fill" : p == .fast ? "hare.fill" : "figure.walk") { pace = p.rawValue }
                }
            }
        } next: { step = 3 }
    }

    private var goalStep: some View {
        page(title: "Pick a daily\nstep goal", subtitle: "Your long ways count towards it.") {
            VStack(spacing: 10) {
                ForEach([(6_000, "A gentle start"), (8_000, "A good everyday target"), (10_000, "The classic"), (12_000, "Going for it")], id: \.0) { g, note in
                    choice(on: goal == g, title: "\(g.formatted()) steps", detail: note, icon: "shoeprints.fill") { goal = g }
                }
            }
        } next: { step = 4 }
    }

    private var locationStep: some View {
        page(title: "Start from\nwhere you are", subtitle: "Allow location so Amble can plan from your spot and tell you if you're ahead or behind on a walk. It stays on your iPhone.",
             nextTitle: "Allow location") {
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Theme.card)
                Image(systemName: "location.fill").font(.system(size: 54, weight: .bold)).foregroundStyle(Theme.walk)
                    .frame(width: 120, height: 120).background(Theme.walkSoft, in: Circle())
            }
            .frame(height: 220)
        } next: {
            Task { _ = await model.location.current(); finish() }
        }
        .overlay(alignment: .bottom) {
            Button("Not now") { finish() }.font(.body.weight(.semibold)).foregroundStyle(Theme.muted).padding(.bottom, 2)
        }
    }

    private func finish() { withAnimation(.easeInOut) { seenIntro = true } }

    // MARK: Pieces

    private func page<C: View>(title: String, subtitle: String, nextTitle: String = "Continue", @ViewBuilder content: () -> C,
                               next: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(Theme.display(36, .heavy)).foregroundStyle(Theme.ink).padding(.top, 34)
                .fixedSize(horizontal: false, vertical: true)
            Text(subtitle).font(.system(size: 17)).foregroundStyle(Theme.muted).padding(.top, 10)
                .fixedSize(horizontal: false, vertical: true)
            content().padding(.top, 28)
            Spacer()
            primary(nextTitle, action: next).padding(.bottom, nextTitle == "Allow location" ? 44 : 8)
        }
        .padding(.horizontal, 24)
    }

    private func primary(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 18, weight: .bold, design: .rounded))
                .frame(maxWidth: .infinity).frame(height: 58)
                .background(Theme.sunset, in: Capsule()).foregroundStyle(.white)
                .shadow(color: Theme.walk.opacity(0.3), radius: 12, y: 5)
        }
    }

    private func point(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                .frame(width: 48, height: 48).background(Theme.sunset, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 17, weight: .bold))
                Text(detail).font(.subheadline).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(14).background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func choice(on: Bool, title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 17, weight: .bold)).foregroundStyle(on ? .white : Theme.walk)
                    .frame(width: 44, height: 44).background(on ? AnyShapeStyle(Theme.sunset) : AnyShapeStyle(Theme.walkSoft), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.ink)
                    Text(detail).font(.subheadline).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(on ? Theme.walk : Theme.faint)
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(on ? Theme.walk : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}
