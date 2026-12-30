import SwiftUI

/// Pip, Amble's walking buddy: a little fox simplified to one soft, slightly wobbly bean shape.
///
/// Drawn the way friendly app mascots usually are: one strong silhouette you can recognise at 30 pt (the two ears
/// make it a fox), only three tones of orange plus cream, no outlines, small eyes rather than googly ones,
/// and the feeling carried by the eyes, the mouth and the tail.
struct Pip: View {
    enum Mood { case happy, cheer, walking, sleepy }
    var mood: Mood = .happy
    /// Freeze the animation (for previews and image rendering).
    var still = false

    var body: some View {
        TimelineView(.animation(paused: still || mood == .sleepy)) { t in
            let s = still ? 0.3 : t.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in PipDrawing(mood: mood, t: s).draw(ctx, size: size) }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct PipDrawing {
    var mood: Pip.Mood
    var t: Double

    static func c(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
    static let fur = c(0xFF8A3D), furDeep = c(0xF06A28), furLight = c(0xFFA460)
    static let cream = c(0xFFF4E6), ink = c(0x3A2620), earIn = c(0xC9481C), blush = c(0xFF7B7B)

    func draw(_ ctx: GraphicsContext, size: CGSize) {
        let u = min(size.width, size.height) / 100
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * u, y: y * u) }
        func r(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x: x * u, y: y * u, width: w * u, height: h * u) }

        let walking = mood == .walking, cheer = mood == .cheer, sleepy = mood == .sleepy
        let phase = t * 8
        let bob = walking ? -abs(sin(phase)) * 2.4 : cheer ? -abs(sin(t * 4.5)) * 3.5 : sin(t * 1.6) * 0.6
        let wag = walking ? sin(phase) * 7 : cheer ? sin(t * 9) * 10 : sin(t * 1.3) * 3
        let squash = sleepy ? 1.04 : 1.0

        // ground shadow
        ctx.fill(Path(ellipseIn: r(27, 91, 46, 6)), with: .color(.black.opacity(0.07)))

        var g = ctx
        g.translateBy(x: 0, y: bob * u)

        // tail: a fat comma behind the body, cream tip, wagging from its base
        var tailCtx = g
        tailCtx.translateBy(x: 74 * u, y: 76 * u)
        tailCtx.rotate(by: .degrees(wag))
        tailCtx.translateBy(x: -74 * u, y: -76 * u)
        var tail = Path()
        tail.move(to: p(66, 82))
        tail.addCurve(to: p(93, 50), control1: p(86, 84), control2: p(97, 66))
        tail.addCurve(to: p(80, 46), control1: p(91, 44), control2: p(84, 43))
        tail.addCurve(to: p(70, 70), control1: p(82, 56), control2: p(76, 64))
        tail.closeSubpath()
        tailCtx.fill(tail, with: .color(Self.furDeep))
        var tip = Path()
        tip.move(to: p(80.5, 46))
        tip.addCurve(to: p(93, 50), control1: p(84, 43), control2: p(91, 44))
        tip.addCurve(to: p(90, 58), control1: p(93.5, 53), control2: p(92.5, 56))
        tip.addCurve(to: p(80.5, 46), control1: p(86, 54), control2: p(82, 51))
        tailCtx.fill(tip, with: .color(Self.cream))

        // feet
        let lift = walking ? sin(phase) : 0
        g.fill(Path(ellipseIn: r(33, 85 - max(0, lift) * 3, 13, 7)), with: .color(Self.furDeep))
        g.fill(Path(ellipseIn: r(54, 85 - max(0, -lift) * 3, 13, 7)), with: .color(Self.furDeep))

        // little paws peeking out from the sides (behind the body); up by the cheeks when cheering
        for side in [-1.0, 1.0] {
            let swing = walking ? side * sin(phase) * 3 : 0
            let cx = 50 + side * (cheer ? 37 : 34), cy = cheer ? 44.0 : 66 + swing
            var paw = g
            paw.translateBy(x: cx * u, y: cy * u)
            paw.rotate(by: .degrees(side * (cheer ? 35 : -20)))
            paw.fill(Path(ellipseIn: r(-5, -7, 10, 14)), with: .color(Self.furDeep))
        }

        // body + head: one bean with two ears, slightly wobbly sides
        var body = Path()
        body.move(to: p(50, 89))
        body.addCurve(to: p(15, 58 * squash), control1: p(29, 89), control2: p(14, 76))
        body.addCurve(to: p(20, 36), control1: p(15.5, 49), control2: p(17, 42))
        body.addCurve(to: p(23, 9), control1: p(18, 26), control2: p(19, 15))          // left ear, outer edge
        body.addCurve(to: p(41, 25), control1: p(29, 11), control2: p(36, 18))          // left ear, inner edge
        body.addQuadCurve(to: p(59, 25), control: p(50, 22))                            // top of head
        body.addCurve(to: p(77, 9), control1: p(64, 18), control2: p(71, 11))           // right ear, inner edge
        body.addCurve(to: p(80, 36), control1: p(81, 15), control2: p(82, 26))          // right ear, outer edge
        body.addCurve(to: p(85, 58 * squash), control1: p(83, 42), control2: p(84.5, 49))
        body.addCurve(to: p(50, 89), control1: p(86, 76), control2: p(71, 89))
        body.closeSubpath()
        g.fill(body, with: .color(Self.fur))

        // soft shading: lighter top-left, deeper bottom-right (clipped to the body)
        var shade = g
        shade.clip(to: body)
        shade.fill(Path(ellipseIn: r(40, 52, 70, 60)), with: .color(Self.furDeep.opacity(0.55)))
        shade.fill(Path(ellipseIn: r(22, 30, 20, 12)), with: .color(Self.furLight.opacity(0.5)))

        // inner ears
        for (tipX, baseA, baseB) in [(25.0, 23.0, 35.0), (75.0, 77.0, 65.0)] {
            var ear = Path()
            ear.move(to: p(tipX, 15))
            ear.addQuadCurve(to: p(baseB, 26), control: p(tipX + (baseB - tipX) * 0.2, 22))
            ear.addQuadCurve(to: p(baseA, 30), control: p((baseA + baseB) / 2, 27))
            ear.closeSubpath()
            g.fill(ear, with: .color(Self.earIn.opacity(0.55)))
        }

        // cream face and belly: the classic fox mask, one wavy shape
        var mask = Path()
        mask.move(to: p(17, 54))
        mask.addCurve(to: p(50, 55), control1: p(27, 45), control2: p(42, 45))
        mask.addCurve(to: p(83, 54), control1: p(58, 45), control2: p(73, 45))
        mask.addCurve(to: p(50, 82), control1: p(78, 70), control2: p(64, 82))
        mask.addCurve(to: p(17, 54), control1: p(36, 82), control2: p(22, 70))
        mask.closeSubpath()
        var maskCtx = g
        maskCtx.clip(to: body)
        maskCtx.fill(mask, with: .color(Self.cream))

        // eyes: small, dark, with a shine; closed arcs when cheering or sleepy
        let blink = !sleepy && !cheer && (Int(t * 2.2) % 9 == 0) && (t * 2.2).truncatingRemainder(dividingBy: 1) < 0.25
        for x in [37.0, 63.0] {
            if cheer {
                var arc = Path()
                arc.move(to: p(x - 5, 44)); arc.addQuadCurve(to: p(x + 5, 44), control: p(x, 37))
                g.stroke(arc, with: .color(Self.ink), style: StrokeStyle(lineWidth: 3 * u, lineCap: .round))
            } else if sleepy || blink {
                var arc = Path()
                arc.move(to: p(x - 5, 42)); arc.addQuadCurve(to: p(x + 5, 42), control: p(x, 46))
                g.stroke(arc, with: .color(Self.ink), style: StrokeStyle(lineWidth: 2.6 * u, lineCap: .round))
            } else {
                let look = walking ? 1.2 : 0
                g.fill(Path(ellipseIn: r(x - 3.8 + look, 37, 7.6, 9.5)), with: .color(Self.ink))
                g.fill(Path(ellipseIn: r(x - 1.6 + look, 38.6, 3, 3)), with: .color(.white))
            }
        }

        // cheeks
        g.fill(Path(ellipseIn: r(23, 51, 10, 6)), with: .color(Self.blush.opacity(0.35)))
        g.fill(Path(ellipseIn: r(67, 51, 10, 6)), with: .color(Self.blush.opacity(0.35)))

        // nose: a soft rounded triangle
        var nose = Path()
        nose.move(to: p(45.5, 53))
        nose.addQuadCurve(to: p(54.5, 53), control: p(50, 51))
        nose.addQuadCurve(to: p(50, 58.5), control: p(54, 56.5))
        nose.addQuadCurve(to: p(45.5, 53), control: p(46, 56.5))
        g.fill(nose, with: .color(Self.ink))

        // mouth
        if cheer {
            var m = Path()
            m.move(to: p(44, 61))
            m.addQuadCurve(to: p(56, 61), control: p(50, 60))
            m.addQuadCurve(to: p(44, 61), control: p(50, 71))
            g.fill(m, with: .color(Self.ink))
            var tongue = Path(); tongue.addEllipse(in: r(47, 64, 6, 3.6))
            g.fill(tongue, with: .color(Self.blush))
        } else if !sleepy {
            var m = Path()
            m.move(to: p(44.5, 60)); m.addQuadCurve(to: p(50, 61), control: p(47, 63.5))
            m.addQuadCurve(to: p(55.5, 60), control: p(53, 63.5))
            g.stroke(m, with: .color(Self.ink), style: StrokeStyle(lineWidth: 2 * u, lineCap: .round, lineJoin: .round))
        }

        if sleepy {
            g.draw(Text("z").font(.system(size: 11 * u, weight: .heavy, design: .rounded)).foregroundStyle(Self.ink.opacity(0.35)), at: p(86, 26))
            g.draw(Text("z").font(.system(size: 7 * u, weight: .heavy, design: .rounded)).foregroundStyle(Self.ink.opacity(0.25)), at: p(93, 16))
        }
    }
}
