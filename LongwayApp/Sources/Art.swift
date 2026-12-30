import SwiftUI

/// Amble's picture language: Pip the fox (Pip.swift), soft hills and a winding path.

typealias Walker = Pip

/// The welcome picture: Pip strolling over soft hills on a winding path towards a little flag, under a low sun.
struct HillScene: View {
    var body: some View {
        ZStack {
            Canvas { ctx, size in
                let w = size.width, h = size.height
                func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * w, y: y * h) }
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0xFCEBD5)))
                // sun
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.6, y: h * 0.06, width: w * 0.26, height: w * 0.26)),
                         with: .color(Color(hex: 0xFFD36E)))
                // far hill
                var far = Path()
                far.move(to: p(0, 0.56))
                far.addCurve(to: p(1, 0.48), control1: p(0.3, 0.36), control2: p(0.62, 0.34))
                far.addLine(to: p(1, 1)); far.addLine(to: p(0, 1)); far.closeSubpath()
                ctx.fill(far, with: .color(Color(hex: 0xCFE8C2)))
                // near hill
                var near = Path()
                near.move(to: p(0, 0.74))
                near.addCurve(to: p(1, 0.7), control1: p(0.35, 0.6), control2: p(0.7, 0.62))
                near.addLine(to: p(1, 1)); near.addLine(to: p(0, 1)); near.closeSubpath()
                ctx.fill(near, with: .color(Color(hex: 0xA9D79B)))
                // the path: a cream ribbon that winds away and gets thinner with distance
                var road = Path()
                road.move(to: p(0.42, 1.0))
                road.addCurve(to: p(0.5, 0.66), control1: p(0.3, 0.86), control2: p(0.68, 0.76))
                road.addCurve(to: p(0.74, 0.42), control1: p(0.36, 0.58), control2: p(0.6, 0.46))
                ctx.stroke(road, with: .color(Color(hex: 0xFFF4E2)), style: StrokeStyle(lineWidth: 16, lineCap: .round))
                ctx.stroke(road, with: .color(Color(hex: 0xF4E3C6)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [6, 9]))
                // flag at the end of the path
                let fx = 0.74 * w, fy = 0.42 * h
                ctx.fill(Path(roundedRect: CGRect(x: fx - 1.5, y: fy - 34, width: 3, height: 34), cornerRadius: 1.5), with: .color(Theme.ink))
                var flag = Path()
                flag.move(to: CGPoint(x: fx + 1, y: fy - 34)); flag.addLine(to: CGPoint(x: fx + 22, y: fy - 28)); flag.addLine(to: CGPoint(x: fx + 1, y: fy - 21))
                flag.closeSubpath()
                ctx.fill(flag, with: .color(Theme.walk))
                // a couple of round trees
                for (x, y, s) in [(0.14, 0.6, 1.0), (0.88, 0.6, 0.8), (0.24, 0.5, 0.6)] {
                    let r = 16 * s
                    ctx.fill(Path(roundedRect: CGRect(x: x * w - 2, y: y * h - 4, width: 4, height: 12 * s), cornerRadius: 2), with: .color(Color(hex: 0x8A6A52)))
                    ctx.fill(Path(ellipseIn: CGRect(x: x * w - r, y: y * h - 2 * r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0x7FC07A)))
                }
            }
            Pip(mood: .walking).frame(width: 130, height: 130).offset(x: -18, y: 62)
        }
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .accessibilityHidden(true)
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
