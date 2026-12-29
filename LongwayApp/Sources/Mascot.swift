import SwiftUI

/// Amble, Longway's mascot: a London urban fox in a sage scarf. Drawn in flat, chunky shapes so it stays crisp at any size.
struct Fox: View {
    enum Mood { case happy, cheer, walking, sleepy }
    var mood: Mood = .happy

    var body: some View {
        if mood == .walking {
            TimelineView(.animation) { t in
                let s = t.date.timeIntervalSinceReferenceDate
                FoxDrawing(mood: mood, bob: sin(s * 9) * 2.2, tail: sin(s * 6) * 9, step: sin(s * 9))
            }
        } else if mood == .cheer {
            TimelineView(.animation) { t in
                let s = t.date.timeIntervalSinceReferenceDate
                FoxDrawing(mood: mood, bob: -abs(sin(s * 4)) * 4, tail: sin(s * 8) * 12, step: 0)
            }
        } else {
            FoxDrawing(mood: mood, bob: 0, tail: 0, step: 0)
        }
    }
}

struct FoxDrawing: View {
    let mood: Fox.Mood
    let bob: Double     // body bounce, in units
    let tail: Double    // tail swing, degrees
    let step: Double    // -1…1, which foot is forward

    static let orange = Color(hex: 0xF2853A)
    static let orangeDeep = Color(hex: 0xD9692A)
    static let dark = Color(hex: 0x3B2418)
    static let cream = Color(hex: 0xFFF5E8)
    static let scarf = Color(hex: 0x6FA35B)
    static let scarfDeep = Color(hex: 0x557F45)

    var body: some View {
        Canvas { ctx, size in
            let u = min(size.width, size.height) / 100
            let ox = (size.width - 100 * u) / 2, oy = (size.height - 100 * u) / 2
            func r(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x: ox + x * u, y: oy + (y + bob) * u, width: w * u, height: h * u) }
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: ox + x * u, y: oy + (y + bob) * u) }
            func oval(_ rect: CGRect, _ c: Color) { ctx.fill(Path(ellipseIn: rect), with: .color(c)) }

            // shadow on the ground
            ctx.fill(Path(ellipseIn: CGRect(x: ox + 28 * u, y: oy + 95 * u, width: 44 * u, height: 5 * u)), with: .color(.black.opacity(0.08)))

            // tail (behind), swinging from its base
            var tailCtx = ctx
            let base = p(66, 80)
            tailCtx.translateBy(x: base.x, y: base.y)
            tailCtx.rotate(by: .degrees(tail - 18))
            tailCtx.fill(Path(ellipseIn: CGRect(x: -2 * u, y: -10 * u, width: 30 * u, height: 17 * u)), with: .color(Self.orange))
            tailCtx.fill(Path(ellipseIn: CGRect(x: 18 * u, y: -8.5 * u, width: 10 * u, height: 13 * u)), with: .color(Self.cream))

            // feet
            let f = mood == .walking ? step * 3 : 0
            oval(r(37 + f, 90, 12, 7), Self.dark)
            oval(r(51 - f, 90, 12, 7), Self.dark)
            // body + belly
            oval(r(30, 60, 40, 36), Self.orange)
            oval(r(39, 66, 22, 27), Self.cream)
            // arms
            if mood == .cheer {
                var a = Path(); a.move(to: p(33, 68)); a.addQuadCurve(to: p(20, 52), control: p(22, 66))
                ctx.stroke(a, with: .color(Self.orangeDeep), style: StrokeStyle(lineWidth: 7 * u, lineCap: .round))
                var b = Path(); b.move(to: p(67, 68)); b.addQuadCurve(to: p(80, 52), control: p(78, 66))
                ctx.stroke(b, with: .color(Self.orangeDeep), style: StrokeStyle(lineWidth: 7 * u, lineCap: .round))
            } else {
                oval(r(26, 68 - f, 10, 17), Self.orangeDeep)
                oval(r(64, 68 + f, 10, 17), Self.orangeDeep)
            }
            // scarf: a band and a hanging end
            ctx.fill(Path(roundedRect: r(31, 57, 38, 9), cornerRadius: 4.5 * u), with: .color(Self.scarf))
            ctx.fill(Path(roundedRect: r(55, 61, 8, 15), cornerRadius: 3 * u), with: .color(Self.scarfDeep))
            ctx.fill(Path(roundedRect: r(55, 72, 8, 3), cornerRadius: 1 * u), with: .color(Self.scarf))

            // ears
            for side in [-1.0, 1.0] {
                var ear = Path()
                ear.move(to: p(50 + side * 26, 28)); ear.addLine(to: p(50 + side * 22, 3)); ear.addLine(to: p(50 + side * 6, 18)); ear.closeSubpath()
                ctx.fill(ear, with: .color(Self.orange))
                var inner = Path()
                inner.move(to: p(50 + side * 22, 25)); inner.addLine(to: p(50 + side * 21, 10)); inner.addLine(to: p(50 + side * 11, 19)); inner.closeSubpath()
                ctx.fill(inner, with: .color(Self.cream))
                var tip = Path()
                tip.move(to: p(50 + side * 23.2, 11)); tip.addLine(to: p(50 + side * 22, 3)); tip.addLine(to: p(50 + side * 15.5, 9)); tip.closeSubpath()
                ctx.fill(tip, with: .color(Self.dark))
            }
            // head
            oval(r(21, 16, 58, 46), Self.orange)
            // white cheeks and muzzle
            oval(r(22, 38, 28, 22), Self.cream)
            oval(r(50, 38, 28, 22), Self.cream)
            oval(r(38, 44, 24, 17), Self.cream)

            // eyes
            switch mood {
            case .cheer:
                for x in [39.0, 61.0] {
                    var e = Path(); e.move(to: p(x - 4.5, 39)); e.addQuadCurve(to: p(x + 4.5, 39), control: p(x, 32))
                    ctx.stroke(e, with: .color(Self.dark), style: StrokeStyle(lineWidth: 2.6 * u, lineCap: .round))
                }
            case .sleepy:
                for x in [39.0, 61.0] {
                    var e = Path(); e.move(to: p(x - 4.5, 37)); e.addQuadCurve(to: p(x + 4.5, 37), control: p(x, 41))
                    ctx.stroke(e, with: .color(Self.dark), style: StrokeStyle(lineWidth: 2.4 * u, lineCap: .round))
                }
            default:
                for x in [39.0, 61.0] {
                    oval(r(x - 4, 32, 8, 10), Self.dark)
                    oval(r(x - 1.6, 33.4, 3.2, 3.6), .white)
                }
            }
            // nose
            ctx.fill(Path(roundedRect: r(45.5, 44, 9, 6.5), cornerRadius: 3.2 * u), with: .color(Self.dark))
            // mouth
            if mood == .cheer || mood == .walking {
                var m = Path(); m.move(to: p(43.5, 52)); m.addQuadCurve(to: p(56.5, 52), control: p(50, 61)); m.closeSubpath()
                ctx.fill(m, with: .color(Color(hex: 0xA8323A)))
                oval(r(46.5, 54.5, 7, 4), Color(hex: 0xF27C86))
            } else {
                var m = Path()
                m.move(to: p(44.5, 52)); m.addQuadCurve(to: p(50, 52.5), control: p(47, 55.5))
                m.addQuadCurve(to: p(55.5, 52), control: p(53, 55.5))
                ctx.stroke(m, with: .color(Self.dark), style: StrokeStyle(lineWidth: 1.8 * u, lineCap: .round))
            }
            // blush
            oval(r(27, 44, 8, 5), Color(hex: 0xFF8C8C).opacity(0.45))
            oval(r(65, 44, 8, 5), Color(hex: 0xFF8C8C).opacity(0.45))
            if mood == .sleepy {
                ctx.draw(Text("z").font(.system(size: 9 * u, weight: .heavy, design: .rounded)).foregroundColor(Theme.muted), at: p(84, 14))
            }
        }
        .accessibilityLabel("Amble the fox")
    }
}

/// Amble saying something: the fox beside a speech bubble.
struct FoxSays: View {
    var mood: Fox.Mood = .happy
    var text: String
    var size: CGFloat = 64
    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Fox(mood: mood).frame(width: size, height: size)
            Text(text)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(Theme.paper, in: BubbleShape())
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

/// A rounded bubble with a little tail on the left, pointing at the fox.
struct BubbleShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(roundedRect: r, cornerRadius: 16)
        p.move(to: CGPoint(x: r.minX + 1, y: r.midY - 7))
        p.addLine(to: CGPoint(x: r.minX - 8, y: r.midY + 2))
        p.addLine(to: CGPoint(x: r.minX + 1, y: r.midY + 6))
        p.closeSubpath()
        return p
    }
}
