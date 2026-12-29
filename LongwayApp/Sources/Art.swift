import SwiftUI

/// Amble's picture language: footsteps and a warm sun. No characters, just walking.

/// A round badge with a walking figure. Used where a friendly picture helps (planning, results, empty pages).
struct Walker: View {
    enum Mood { case happy, cheer, walking, sleepy }
    var mood: Mood = .happy

    var body: some View {
        GeometryReader { g in
            let d = min(g.size.width, g.size.height)
            TimelineView(.animation(paused: mood != .walking)) { t in
                let s = t.date.timeIntervalSinceReferenceDate
                let bob = mood == .walking ? sin(s * 7) * d * 0.02 : 0
                ZStack {
                    Circle().fill(mood == .sleepy ? AnyShapeStyle(Theme.paper) : AnyShapeStyle(Theme.sunset))
                    Circle().strokeBorder(.white.opacity(0.35), lineWidth: d * 0.03).padding(d * 0.06)
                    Image(systemName: symbol)
                        .font(.system(size: d * 0.46, weight: .semibold))
                        .foregroundStyle(mood == .sleepy ? Theme.faint : .white)
                        .offset(y: bob)
                }
                .frame(width: d, height: d)
                .shadow(color: mood == .sleepy ? .clear : Theme.walk.opacity(0.25), radius: d * 0.12, y: d * 0.05)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private var symbol: String {
        switch mood {
        case .happy: return "figure.walk"
        case .cheer: return "figure.walk.motion"
        case .walking: return "figure.walk"
        case .sleepy: return "figure.stand"
        }
    }
}

/// A short message next to a walker badge.
struct Says: View {
    var mood: Walker.Mood = .happy
    let text: String
    var size: CGFloat = 56
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Walker(mood: mood).frame(width: size, height: size)
            Text(text).font(.system(size: 16, weight: .medium)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14).padding(.vertical, 11)
                .background(Theme.paper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

/// A trail of footprints winding up to a flag: the landing page picture and the app icon's idea.
struct FootTrail: View {
    var color: Color = Theme.walk
    var animate = true
    @State private var shown: CGFloat = 0

    var body: some View {
        Canvas { ctx, s in
            let path = Self.curve(in: s)
            let n = 14
            for i in 0..<n {
                let t = (CGFloat(i) + 0.5) / CGFloat(n)
                let (p, angle) = Self.point(path: path, t: t, size: s)
                let side: CGFloat = i % 2 == 0 ? -1 : 1
                let off = CGPoint(x: cos(angle + .pi / 2) * side * s.width * 0.022, y: sin(angle + .pi / 2) * side * s.width * 0.022)
                var c = ctx
                c.translateBy(x: p.x + off.x, y: p.y + off.y)
                c.rotate(by: .radians(angle + .pi / 2))
                let w = s.width * 0.034, h = s.width * 0.06
                c.fill(Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h)), with: .color(color.opacity(0.35 + 0.65 * t)))
                c.fill(Path(ellipseIn: CGRect(x: -w * 0.4, y: -h * 0.95, width: w * 0.8, height: w * 0.8)), with: .color(color.opacity(0.35 + 0.65 * t)))
            }
            // Flag at the end
            do {
                let end = Self.point(path: path, t: 1, size: s).0
                var pole = Path(); pole.move(to: end); pole.addLine(to: CGPoint(x: end.x, y: end.y - s.height * 0.16))
                ctx.stroke(pole, with: .color(Theme.ink), style: StrokeStyle(lineWidth: s.width * 0.012, lineCap: .round))
                var flag = Path()
                flag.move(to: CGPoint(x: end.x, y: end.y - s.height * 0.16))
                flag.addLine(to: CGPoint(x: end.x + s.width * 0.09, y: end.y - s.height * 0.13))
                flag.addLine(to: CGPoint(x: end.x, y: end.y - s.height * 0.10))
                ctx.fill(flag, with: .color(Theme.walk))
                ctx.fill(Path(ellipseIn: CGRect(x: end.x - s.width * 0.03, y: end.y - s.width * 0.012, width: s.width * 0.06, height: s.width * 0.024)), with: .color(Theme.ink.opacity(0.15)))
            }
        }
        .mask(alignment: .bottom) {
            // Reveal from the bottom up, like the steps being taken.
            GeometryReader { g in Rectangle().frame(height: g.size.height * (animate ? shown : 1)).frame(maxHeight: .infinity, alignment: .bottom) }
        }
        .onAppear { if animate { withAnimation(.easeOut(duration: 1.4)) { shown = 1 } } }
        .accessibilityHidden(true)
    }

    static func curve(in s: CGSize) -> (CGPoint, CGPoint, CGPoint, CGPoint) {
        (CGPoint(x: s.width * 0.2, y: s.height * 0.95), CGPoint(x: s.width * 1.0, y: s.height * 0.75),
         CGPoint(x: s.width * 0.0, y: s.height * 0.4), CGPoint(x: s.width * 0.72, y: s.height * 0.2))
    }
    static func point(path c: (CGPoint, CGPoint, CGPoint, CGPoint), t: CGFloat, size: CGSize) -> (CGPoint, Double) {
        func b(_ t: CGFloat) -> CGPoint {
            let u = 1 - t
            return CGPoint(x: u*u*u*c.0.x + 3*u*u*t*c.1.x + 3*u*t*t*c.2.x + t*t*t*c.3.x,
                           y: u*u*u*c.0.y + 3*u*u*t*c.1.y + 3*u*t*t*c.2.y + t*t*t*c.3.y)
        }
        let p = b(t), q = b(min(1, t + 0.01)), r = b(max(0, t - 0.01))
        return (p, atan2(q.y - r.y, q.x - r.x))
    }
}

/// The app's mark: footprints on a sunset square.
struct LogoMark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.sunset)
            Image(systemName: "shoeprints.fill").font(.system(size: 16, weight: .bold)).foregroundStyle(.white).rotationEffect(.degrees(-20))
        }
    }
}
