import SwiftUI

/// Amble's picture language: footsteps and a warm sun. No characters, just walking.

/// Pip, Amble's walking buddy: a round little sun with big eyes, stubby legs and a leaf on top.
/// Flat shapes, no outlines, so it stays soft and friendly at any size.
typealias Walker = Pip

struct Pip: View {
    enum Mood { case happy, cheer, walking, sleepy }
    var mood: Mood = .happy

    var body: some View {
        TimelineView(.animation(paused: mood == .sleepy || mood == .happy)) { t in
            let s = t.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                draw(ctx, size: size, t: s)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    static let body = Color(hex: 0xFF8A3D), bodyDeep = Color(hex: 0xEE6A24), belly = Color(hex: 0xFFC08A)
    static let ink = Color(hex: 0x2A1E1A), leaf = Color(hex: 0x58B368), cheek = Color(hex: 0xFF6F7D)

    private func draw(_ ctx: GraphicsContext, size: CGSize, t: Double) {
        let u = min(size.width, size.height) / 100
        func r(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x: x * u, y: y * u, width: w * u, height: h * u) }
        let walking = mood == .walking, cheer = mood == .cheer
        let step = walking ? sin(t * 9) : 0
        let bob = walking ? abs(sin(t * 9)) * -2.2 : (cheer ? abs(sin(t * 5)) * -4 : 0)

        // shadow
        ctx.fill(Path(ellipseIn: r(28, 90, 44, 7)), with: .color(.black.opacity(0.08)))

        var c = ctx
        c.translateBy(x: 0, y: bob * u)

        // legs and feet
        for (i, x) in [41.0, 55.0].enumerated() {
            let swing = (i == 0 ? step : -step) * 4
            c.fill(Path(roundedRect: r(x + swing * 0.3, 72, 5, 14), cornerRadius: 2.5 * u), with: .color(Self.bodyDeep))
            c.fill(Path(ellipseIn: r(x - 2.5 + swing, 83 + (i == 0 ? max(0, -step) : max(0, step)) * -2, 10, 6)), with: .color(Self.ink))
        }
        // arms
        let armUp = cheer ? -14.0 : 0
        for side in [-1.0, 1.0] {
            var arm = Path()
            let sx = 50 + side * 30, sy = 54.0
            arm.move(to: CGPoint(x: sx * u, y: sy * u))
            arm.addLine(to: CGPoint(x: (sx + side * 7) * u, y: (sy + 9 + armUp + (walking ? side * step * 3 : 0)) * u))
            c.stroke(arm, with: .color(Self.bodyDeep), style: StrokeStyle(lineWidth: 5 * u, lineCap: .round))
        }
        // body
        c.fill(Path(ellipseIn: r(18, 22, 64, 60)), with: .color(Self.body))
        c.fill(Path(ellipseIn: r(32, 50, 36, 28)), with: .color(Self.belly.opacity(0.6)))
        c.fill(Path(ellipseIn: r(27, 28, 16, 10)), with: .color(.white.opacity(0.25)))
        // leaf
        var stem = Path(); stem.move(to: CGPoint(x: 50 * u, y: 23 * u)); stem.addLine(to: CGPoint(x: 51 * u, y: 15 * u))
        c.stroke(stem, with: .color(Self.leaf), style: StrokeStyle(lineWidth: 2.4 * u, lineCap: .round))
        var leaf = Path()
        leaf.move(to: CGPoint(x: 51 * u, y: 16 * u))
        leaf.addQuadCurve(to: CGPoint(x: 64 * u, y: 9 * u), control: CGPoint(x: 55 * u, y: 6 * u))
        leaf.addQuadCurve(to: CGPoint(x: 51 * u, y: 16 * u), control: CGPoint(x: 62 * u, y: 17 * u))
        c.fill(leaf, with: .color(Self.leaf))
        // eyes
        if mood == .sleepy {
            for x in [39.0, 61.0] {
                var lid = Path()
                lid.addArc(center: CGPoint(x: x * u, y: 45 * u), radius: 5 * u, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false)
                c.stroke(lid, with: .color(Self.ink), style: StrokeStyle(lineWidth: 2.4 * u, lineCap: .round))
            }
        } else {
            let blink = (Int(t * 10) % 37 == 0)
            for x in [39.0, 61.0] {
                c.fill(Path(ellipseIn: r(x - 8, 35, 16, blink ? 3 : 18)), with: .color(.white))
                if !blink {
                    c.fill(Path(ellipseIn: r(x - 3.5 + (walking ? 1.5 : 0.5), 41, 8, 9)), with: .color(Self.ink))
                    c.fill(Path(ellipseIn: r(x - 1 + (walking ? 1.5 : 0.5), 42, 3, 3)), with: .color(.white))
                }
            }
        }
        // cheeks
        c.fill(Path(ellipseIn: r(25, 54, 9, 5)), with: .color(Self.cheek.opacity(0.45)))
        c.fill(Path(ellipseIn: r(66, 54, 9, 5)), with: .color(Self.cheek.opacity(0.45)))
        // mouth
        if cheer {
            var m = Path()
            m.move(to: CGPoint(x: 43 * u, y: 57 * u))
            m.addQuadCurve(to: CGPoint(x: 57 * u, y: 57 * u), control: CGPoint(x: 50 * u, y: 69 * u))
            m.closeSubpath()
            c.fill(m, with: .color(Self.ink))
        } else {
            var m = Path()
            m.move(to: CGPoint(x: 45 * u, y: 58 * u))
            m.addQuadCurve(to: CGPoint(x: 55 * u, y: 58 * u), control: CGPoint(x: 50 * u, y: mood == .sleepy ? 60 * u : 63 * u))
            c.stroke(m, with: .color(Self.ink), style: StrokeStyle(lineWidth: 2.4 * u, lineCap: .round))
        }
        if mood == .sleepy {
            c.draw(Text("z").font(.system(size: 12 * u, weight: .heavy, design: .rounded)).foregroundStyle(Self.ink.opacity(0.4)),
                   at: CGPoint(x: 80 * u, y: 22 * u))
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
            Pip(mood: mood).frame(width: size, height: size)
            Text(text).font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14).padding(.vertical, 11)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.edge, lineWidth: 2))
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
