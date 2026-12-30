import SwiftUI

/// Lamlim's own drawings for things there's no emoji for: Gulf coffee, majlis pieces, Eid things and
/// posters of made-up stars. Flat cartoon shapes with a dark outline, drawn in a 100×100 box.
struct CustomArt: View {
    let id: String
    var body: some View {
        Canvas { ctx, size in
            let u = min(size.width, size.height) / 100
            var d = Draw(ctx: ctx, u: u)
            switch id {
            case "dallah": d.dallah()
            case "finjan": d.finjan()
            case "dates": d.dates()
            case "mabkhara": d.mabkhara()
            case "maamoul": d.maamoul()
            case "istikana": d.istikana()
            case "cushion": d.cushion()
            case "fanous": d.fanous()
            case "spices": d.spices()
            case "eidiya": d.eidiya()
            case "oud": d.oud()
            case "baloot": d.baloot()
            case "shemagh": d.shemagh()
            case "pomegranate": d.pomegranate()
            case "posterBall": d.poster(.ball)
            case "posterDrift": d.poster(.drift)
            case "posterSinger": d.poster(.singer)
            case "posterGamer": d.poster(.gamer)
            default: d.fill(Path(ellipseIn: d.r(20, 20, 60, 60)), Theme.gold)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct Draw {
    var ctx: GraphicsContext
    let u: CGFloat
    let line = Color(hex: 0x3A2A22)

    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * u, y: y * u) }
    func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x * u, y: y * u, width: w * u, height: h * u) }
    func fill(_ path: Path, _ c: Color) { ctx.fill(path, with: .color(c)) }
    func ink(_ path: Path, _ c: Color, w: CGFloat = 2.6) {
        ctx.fill(path, with: .color(c))
        ctx.stroke(path, with: .color(line), style: StrokeStyle(lineWidth: w * u, lineCap: .round, lineJoin: .round))
    }
    func stroke(_ path: Path, _ c: Color, w: CGFloat) {
        ctx.stroke(path, with: .color(c), style: StrokeStyle(lineWidth: w * u, lineCap: .round, lineJoin: .round))
    }
    func shine(_ rect: CGRect, _ a: Double = 0.45) { ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(a))) }
    func text(_ s: String, _ x: CGFloat, _ y: CGFloat, size: CGFloat, color: Color, font: String = "Lalezar") {
        ctx.draw(Text(s).font(.custom(font, size: size * u)).foregroundColor(color), at: p(x, y))
    }

    // MARK: Gulf coffee

    mutating func dallah() {
        let gold = Color(hex: 0xF1B84B), deep = Color(hex: 0xC4841F)
        // spout: the long beak
        var spout = Path()
        spout.move(to: p(36, 64)); spout.addCurve(to: p(8, 24), control1: p(22, 60), control2: p(14, 40))
        spout.addLine(to: p(16, 24)); spout.addCurve(to: p(40, 56), control1: p(22, 38), control2: p(28, 50))
        spout.closeSubpath()
        ink(spout, deep)
        // handle
        var handle = Path()
        handle.move(to: p(64, 46)); handle.addCurve(to: p(70, 80), control1: p(90, 46), control2: p(90, 76))
        stroke(handle, line, w: 9); stroke(handle, deep, w: 4.5)
        // body
        var body = Path()
        body.move(to: p(24, 92)); body.addCurve(to: p(40, 54), control1: p(18, 74), control2: p(34, 62))
        body.addLine(to: p(36, 42)); body.addLine(to: p(64, 42)); body.addLine(to: p(60, 54))
        body.addCurve(to: p(76, 92), control1: p(66, 62), control2: p(82, 74)); body.closeSubpath()
        ink(body, gold)
        fill(Path(r(30, 70, 40, 5)), deep.opacity(0.6))
        shine(r(32, 72, 8, 14))
        // lid and finial
        var lid = Path(); lid.move(to: p(36, 42)); lid.addCurve(to: p(64, 42), control1: p(40, 26), control2: p(60, 26)); lid.closeSubpath()
        ink(lid, gold)
        ink(Path(ellipseIn: r(45, 16, 10, 12)), deep)
        ink(Path(roundedRect: r(22, 88, 56, 8), cornerRadius: 3 * u), deep)
    }

    mutating func finjan() {
        // saucer
        ink(Path(ellipseIn: r(10, 70, 80, 18)), Color(hex: 0xF4EFE6))
        fill(Path(ellipseIn: r(26, 74, 48, 9)), Color(hex: 0x23A39B).opacity(0.5))
        // cup
        var cup = Path()
        cup.move(to: p(24, 34)); cup.addLine(to: p(76, 34)); cup.addCurve(to: p(50, 82), control1: p(76, 66), control2: p(64, 82))
        cup.addCurve(to: p(24, 34), control1: p(36, 82), control2: p(24, 66)); cup.closeSubpath()
        ink(cup, .white)
        // turquoise and gold band
        var band = Path(); band.addRect(r(20, 46, 60, 9))
        var clip = ctx; clip.clip(to: cup)
        clip.fill(band, with: .color(Color(hex: 0x23A39B)))
        for i in 0..<5 { clip.fill(Path(ellipseIn: r(26 + CGFloat(i) * 11, 48, 5, 5)), with: .color(Color(hex: 0xF1B84B))) }
        // Gulf coffee is golden
        ink(Path(ellipseIn: r(24, 28, 52, 12)), Color(hex: 0xD9A441))
        fill(Path(ellipseIn: r(30, 30, 40, 7)), Color(hex: 0xE9BE62))
        shine(r(30, 58, 6, 12), 0.6)
    }

    mutating func dates() {
        // a turquoise bowl full of glossy dates
        let date = Color(hex: 0x7A3A1A), dateHi = Color(hex: 0xA65A2C)
        let spots: [(CGFloat, CGFloat, Double)] = [(18, 34, -20), (38, 26, 10), (58, 28, -8), (30, 44, 25), (52, 42, -30), (68, 40, 15)]
        for (x, y, a) in spots {
            var c = ctx
            c.translateBy(x: (x + 12) * u, y: (y + 9) * u); c.rotate(by: .degrees(a))
            let e = Path(ellipseIn: CGRect(x: -12 * u, y: -8 * u, width: 24 * u, height: 16 * u))
            c.fill(e, with: .color(date)); c.stroke(e, with: .color(line), lineWidth: 2.4 * u)
            c.fill(Path(ellipseIn: CGRect(x: -7 * u, y: -6 * u, width: 9 * u, height: 4 * u)), with: .color(dateHi))
        }
        var bowl = Path()
        bowl.move(to: p(8, 52)); bowl.addLine(to: p(92, 52)); bowl.addCurve(to: p(50, 92), control1: p(90, 80), control2: p(70, 92))
        bowl.addCurve(to: p(8, 52), control1: p(30, 92), control2: p(10, 80)); bowl.closeSubpath()
        ink(bowl, Color(hex: 0x1FA39C))
        var clip = ctx; clip.clip(to: bowl)
        for i in 0..<7 { clip.fill(StarPattern.star(center: p(14 + CGFloat(i) * 12, 66), r: 3.4 * u), with: .color(Color(hex: 0xFFE6A3))) }
        fill(Path(r(10, 52, 80, 3)), .white.opacity(0.35))
    }

    mutating func mabkhara() {
        let wood = Color(hex: 0x8B4A2B), woodHi = Color(hex: 0xB0663E), gold = Color(hex: 0xF1B84B)
        // smoke
        for (i, x) in [44.0, 54.0].enumerated() {
            var s = Path(); s.move(to: p(x, 30))
            s.addCurve(to: p(x + (i == 0 ? -6 : 6), y: 4), control1: p(x - 8, 22), control2: p(x + 8, 14))
            stroke(s, Color(hex: 0xD8D2E8), w: 4)
        }
        var top = Path()
        top.move(to: p(20, 32)); top.addLine(to: p(80, 32)); top.addLine(to: p(68, 50)); top.addLine(to: p(32, 50)); top.closeSubpath()
        ink(top, woodHi)
        fill(Path(ellipseIn: r(26, 28, 48, 9)), Color(hex: 0x3B2418))
        fill(Path(ellipseIn: r(42, 29, 6, 4)), Color(hex: 0xFF8A3D)); fill(Path(ellipseIn: r(52, 30, 5, 3)), Color(hex: 0xFFB13D))
        ink(Path(r(38, 50, 24, 16)), wood)
        var base = Path()
        base.move(to: p(30, 66)); base.addLine(to: p(70, 66)); base.addLine(to: p(78, 92)); base.addLine(to: p(22, 92)); base.closeSubpath()
        ink(base, woodHi)
        for (x, y) in [(30.0, 40.0), (50, 40), (70, 40), (36, 80), (50, 80), (64, 80), (50, 58)] {
            ink(Path(ellipseIn: r(x - 3, y - 3, 6, 6)), gold, w: 1.4)
        }
    }

    mutating func maamoul() {
        // three stamped cookies dusted with sugar
        for (x, y) in [(10.0, 44.0), (48, 44), (29, 14)] {
            let c = r(x, y, 42, 42)
            ink(Path(ellipseIn: c), Color(hex: 0xF2C98A))
            fill(Path(ellipseIn: c.insetBy(dx: 5 * u, dy: 5 * u)), Color(hex: 0xE6B371))
            for k in 0..<8 {
                let a = Double(k) / 8 * 2 * .pi
                var l = Path()
                l.move(to: CGPoint(x: c.midX + cos(a) * 6 * u, y: c.midY + sin(a) * 6 * u))
                l.addLine(to: CGPoint(x: c.midX + cos(a) * 15 * u, y: c.midY + sin(a) * 15 * u))
                stroke(l, Color(hex: 0xB97E3E), w: 2.2)
            }
            for k in 0..<10 {
                let a = Double(k) * 2.4, rr = Double(k % 5) * 3 + 4
                fill(Path(ellipseIn: CGRect(x: c.midX + cos(a) * rr * u, y: c.midY + sin(a) * rr * u, width: 2.4 * u, height: 2.4 * u)), .white.opacity(0.9))
            }
        }
    }

    mutating func istikana() {
        ink(Path(ellipseIn: r(18, 78, 64, 14)), Color(hex: 0xF1B84B))
        var glass = Path()
        glass.move(to: p(30, 20)); glass.addLine(to: p(70, 20))
        glass.addCurve(to: p(62, 52), control1: p(70, 38), control2: p(60, 44))
        glass.addCurve(to: p(68, 84), control1: p(64, 62), control2: p(72, 76))
        glass.addLine(to: p(32, 84))
        glass.addCurve(to: p(38, 52), control1: p(28, 76), control2: p(36, 62))
        glass.addCurve(to: p(30, 20), control1: p(40, 44), control2: p(30, 38)); glass.closeSubpath()
        var clip = ctx; clip.clip(to: glass)
        clip.fill(Path(r(0, 0, 100, 100)), with: .color(Color(hex: 0xE9F6F7)))
        clip.fill(Path(r(0, 32, 100, 70)), with: .color(Color(hex: 0xC6361F)))
        clip.fill(Path(r(0, 32, 100, 5)), with: .color(Color(hex: 0xE65B33)))
        stroke(glass, line, w: 2.6)
        fill(Path(r(30, 18, 40, 4)), Color(hex: 0xF1B84B))
        shine(r(36, 38, 5, 30), 0.5)
    }

    mutating func cushion() {
        // a majlis floor cushion: red with a woven diamond band and tassels
        let red = Color(hex: 0xC93A33)
        let body = Path(roundedRect: r(6, 26, 88, 50), cornerRadius: 16 * u)
        ink(body, red)
        var clip = ctx; clip.clip(to: body)
        clip.fill(Path(r(0, 42, 100, 18)), with: .color(Color(hex: 0x1F3F7A)))
        for i in 0..<8 {
            var dmd = Path()
            let cx = 10 + CGFloat(i) * 12
            dmd.move(to: p(cx, 43)); dmd.addLine(to: p(cx + 6, 51)); dmd.addLine(to: p(cx, 59)); dmd.addLine(to: p(cx - 6, 51)); dmd.closeSubpath()
            clip.fill(dmd, with: .color(i % 2 == 0 ? Color(hex: 0xF1B84B) : .white))
        }
        stroke(body, line, w: 2.6)
        for x in [8.0, 92.0] {
            ink(Path(ellipseIn: r(x - 5, 22, 10, 10)), Color(hex: 0xF1B84B), w: 1.8)
            ink(Path(ellipseIn: r(x - 5, 70, 10, 10)), Color(hex: 0xF1B84B), w: 1.8)
        }
        shine(r(18, 30, 24, 7), 0.3)
    }

    mutating func fanous() {
        let gold = Color(hex: 0xE5A93A), deep = Color(hex: 0xB37320)
        var dome = Path(); dome.move(to: p(26, 32)); dome.addCurve(to: p(74, 32), control1: p(30, 10), control2: p(70, 10)); dome.closeSubpath()
        ink(dome, gold)
        ink(Path(r(22, 30, 56, 6)), deep)
        // glass panes glowing
        var bodyP = Path()
        bodyP.move(to: p(26, 36)); bodyP.addLine(to: p(74, 36)); bodyP.addLine(to: p(66, 78)); bodyP.addLine(to: p(34, 78)); bodyP.closeSubpath()
        ink(bodyP, Color(hex: 0xFFE08A))
        var clip = ctx; clip.clip(to: bodyP)
        clip.fill(Path(r(26, 36, 14, 44)), with: .color(Color(hex: 0xE84A4A).opacity(0.85)))
        clip.fill(Path(r(60, 36, 16, 44)), with: .color(Color(hex: 0x23A39B).opacity(0.85)))
        clip.fill(Path(ellipseIn: r(42, 46, 16, 22)), with: .color(Color(hex: 0xFFF6C8)))
        stroke(bodyP, line, w: 2.6)
        for x in [40.0, 60.0] { var l = Path(); l.move(to: p(x, 36)); l.addLine(to: p(x - (x - 50) * 0.2, 78)); stroke(l, deep, w: 2.4) }
        var base = Path(); base.move(to: p(34, 78)); base.addLine(to: p(66, 78)); base.addLine(to: p(72, 90)); base.addLine(to: p(28, 90)); base.closeSubpath()
        ink(base, gold)
        var ring = Path(); ring.addArc(center: p(50, 10), radius: 6 * u, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        stroke(ring, line, w: 5); stroke(ring, gold, w: 2.4)
        var tip = Path(); tip.move(to: p(50, 14)); tip.addLine(to: p(50, 20)); stroke(tip, line, w: 3)
    }

    mutating func spices() {
        let cols: [(Color, Color)] = [(Color(hex: 0xF3A417), Color(hex: 0xD1860A)), (Color(hex: 0xD9442B), Color(hex: 0xA92E1C)), (Color(hex: 0x6E8B2E), Color(hex: 0x4F6A1C))]
        for (i, (c, dc)) in cols.enumerated() {
            let x = 6 + CGFloat(i) * 30
            var cone = Path(); cone.move(to: p(x + 2, 66)); cone.addQuadCurve(to: p(x + 28, 66), control: p(x + 15, 14 + CGFloat(i % 2) * 8)); cone.closeSubpath()
            ink(cone, c)
            fill(Path(ellipseIn: r(x + 9, 34 + CGFloat(i % 2) * 6, 6, 10)), .white.opacity(0.3))
            ink(Path(roundedRect: r(x, 64, 32, 24), cornerRadius: 6 * u), dc)
            fill(Path(r(x + 3, 70, 26, 3)), .white.opacity(0.3))
        }
    }

    mutating func eidiya() {
        // a green Eid money envelope with a gold crescent, a banknote peeking out
        let note = Path(roundedRect: r(22, 8, 56, 40), cornerRadius: 4 * u)
        ink(note, Color(hex: 0x9ED07A))
        ink(Path(ellipseIn: r(42, 18, 16, 16)), Color(hex: 0xC8E9B0), w: 1.8)
        var env = Path(roundedRect: r(10, 30, 80, 58), cornerRadius: 8 * u)
        ink(env, Color(hex: 0x1F8E5A))
        var flap = Path(); flap.move(to: p(10, 34)); flap.addLine(to: p(50, 62)); flap.addLine(to: p(90, 34))
        stroke(flap, Color(hex: 0x146C43), w: 3)
        // crescent
        var cres = Path(); cres.addEllipse(in: r(38, 58, 22, 22))
        ctx.fill(cres, with: .color(Color(hex: 0xF7C64B)))
        ctx.fill(Path(ellipseIn: r(44, 55, 20, 20)), with: .color(Color(hex: 0x1F8E5A)))
        fill(StarPattern.star(center: p(64, 66), r: 4 * u), Color(hex: 0xF7C64B))
    }

    mutating func oud() {
        // a faceted purple perfume bottle with a tall gold cap
        let glass = Color(hex: 0x7E3FC4), glassHi = Color(hex: 0xA772E3), gold = Color(hex: 0xF1B84B)
        var bottle = Path()
        bottle.move(to: p(50, 34)); bottle.addLine(to: p(78, 52)); bottle.addLine(to: p(70, 92)); bottle.addLine(to: p(30, 92)); bottle.addLine(to: p(22, 52)); bottle.closeSubpath()
        ink(bottle, glass)
        var facet = Path(); facet.move(to: p(50, 34)); facet.addLine(to: p(50, 92)); stroke(facet, glassHi, w: 2)
        var facet2 = Path(); facet2.move(to: p(22, 52)); facet2.addLine(to: p(78, 52)); stroke(facet2, glassHi, w: 2)
        fill(Path(r(30, 56, 6, 28)), .white.opacity(0.35))
        ink(Path(roundedRect: r(42, 24, 16, 12), cornerRadius: 3 * u), gold)
        var cap = Path(); cap.move(to: p(44, 24)); cap.addQuadCurve(to: p(50, 2), control: p(38, 10)); cap.addQuadCurve(to: p(56, 24), control: p(62, 10)); cap.closeSubpath()
        ink(cap, gold)
        ink(Path(ellipseIn: r(44, 62, 12, 12)), gold, w: 1.6)
    }

    mutating func baloot() {
        // a fan of three playing cards, the Gulf's favourite game
        let specs: [(Double, String, Color)] = [(-22, "♠", line), (0, "♥", Color(hex: 0xD8332E)), (22, "♦", Color(hex: 0xD8332E))]
        for (a, suit, col) in specs {
            var c = ctx
            c.translateBy(x: 50 * u, y: 86 * u); c.rotate(by: .degrees(a)); c.translateBy(x: -50 * u, y: -86 * u)
            let card = Path(roundedRect: r(30, 14, 40, 60), cornerRadius: 6 * u)
            c.fill(card, with: .color(.white)); c.stroke(card, with: .color(line), lineWidth: 2.6 * u)
            c.draw(Text(suit).font(.system(size: 26 * u, weight: .bold)).foregroundColor(col), at: p(50, 44))
            c.draw(Text(a == 0 ? "A" : a < 0 ? "K" : "Q").font(.system(size: 11 * u, weight: .heavy)).foregroundColor(col), at: p(37, 22))
        }
    }

    mutating func shemagh() {
        // the red-and-white checked headscarf, folded into a triangle with a fringe
        var tri = Path(); tri.move(to: p(6, 26)); tri.addLine(to: p(94, 26)); tri.addLine(to: p(50, 90)); tri.closeSubpath()
        var clip = ctx; clip.clip(to: tri)
        clip.fill(Path(r(0, 0, 100, 100)), with: .color(.white))
        for i in 0..<12 {
            let o = CGFloat(i) * 9
            clip.fill(Path(r(o, 0, 3.5, 100)), with: .color(Color(hex: 0xD52B2B)))
            clip.fill(Path(r(0, 24 + o, 100, 3.5)), with: .color(Color(hex: 0xD52B2B)))
        }
        stroke(tri, line, w: 2.6)
        for i in 0..<10 {
            let t = CGFloat(i) / 9
            let a = p(6 + 44 * t, 26 + 64 * t)
            var f = Path(); f.move(to: a); f.addLine(to: CGPoint(x: a.x - 5 * u, y: a.y + 3 * u))
            stroke(f, Color(hex: 0xD52B2B), w: 2)
        }
        fill(Path(r(6, 26, 88, 3)), Color(hex: 0xD52B2B))
    }

    mutating func pomegranate() {
        ink(Path(ellipseIn: r(12, 22, 76, 72)), Color(hex: 0xD63B4A))
        var crown = Path()
        crown.move(to: p(38, 26)); crown.addLine(to: p(40, 10)); crown.addLine(to: p(46, 20)); crown.addLine(to: p(50, 8))
        crown.addLine(to: p(54, 20)); crown.addLine(to: p(60, 10)); crown.addLine(to: p(62, 26)); crown.closeSubpath()
        ink(crown, Color(hex: 0xA82634))
        shine(r(24, 34, 16, 12), 0.35)
        fill(Path(ellipseIn: r(60, 64, 16, 14)), Color(hex: 0xA82634).opacity(0.4))
    }

    // MARK: Posters of made-up stars (no real people)

    enum PosterKind { case ball, drift, singer, gamer }

    mutating func poster(_ k: PosterKind) {
        let frame = r(10, 4, 80, 92)
        let bg: [Color]
        switch k {
        case .ball: bg = [Color(hex: 0x1FA24A), Color(hex: 0x0D6B33)]
        case .drift: bg = [Color(hex: 0x2B2F7A), Color(hex: 0x111433)]
        case .singer: bg = [Color(hex: 0xFF6FB5), Color(hex: 0x9B3FE0)]
        case .gamer: bg = [Color(hex: 0x7A3CF0), Color(hex: 0x2C1470)]
        }
        let card = Path(roundedRect: frame, cornerRadius: 5 * u)
        ctx.fill(card, with: .linearGradient(Gradient(colors: bg), startPoint: p(50, 4), endPoint: p(50, 96)))
        var clip = ctx; clip.clip(to: card)
        switch k {
        case .ball:
            // a big green #7 jersey and a ball: the neighbourhood's favourite striker
            for i in 0..<6 { clip.fill(Path(r(10 + CGFloat(i) * 16, 4, 8, 92)), with: .color(.white.opacity(0.07))) }
            var shirt = Path()
            shirt.move(to: p(30, 26)); shirt.addLine(to: p(42, 20)); shirt.addQuadCurve(to: p(58, 20), control: p(50, 28))
            shirt.addLine(to: p(70, 26)); shirt.addLine(to: p(80, 40)); shirt.addLine(to: p(70, 46)); shirt.addLine(to: p(68, 80))
            shirt.addLine(to: p(32, 80)); shirt.addLine(to: p(30, 46)); shirt.addLine(to: p(20, 40)); shirt.closeSubpath()
            clip.fill(shirt, with: .color(.white)); clip.stroke(shirt, with: .color(line), lineWidth: 2.4 * u)
            clip.fill(Path(r(30, 26, 6, 54)), with: .color(Color(hex: 0x1FA24A)))
            clip.fill(Path(r(64, 26, 6, 54)), with: .color(Color(hex: 0x1FA24A)))
            clip.draw(Text("٧").font(.custom("Lalezar", size: 34 * u)).foregroundColor(Color(hex: 0x0D6B33)), at: p(50, 54))
            clip.draw(Text("⚽").font(.system(size: 18 * u)), at: p(76, 84))
            clip.draw(Text("الهدّاف").font(.custom("Lalezar", size: 12 * u)).foregroundColor(.white), at: p(50, 12))
        case .drift:
            // a car sliding sideways in a cloud of smoke
            for i in 0..<5 {
                clip.fill(Path(ellipseIn: r(10 + CGFloat(i) * 9, 54 - CGFloat(i % 2) * 6, 22, 18)), with: .color(.white.opacity(0.75 - Double(i) * 0.1)))
            }
            var car = Path()
            car.move(to: p(34, 66)); car.addLine(to: p(38, 54)); car.addLine(to: p(52, 48)); car.addLine(to: p(70, 48))
            car.addLine(to: p(82, 56)); car.addLine(to: p(86, 66)); car.closeSubpath()
            clip.fill(car, with: .color(Color(hex: 0xFFC233))); clip.stroke(car, with: .color(line), lineWidth: 2.2 * u)
            clip.fill(Path(r(50, 51, 18, 6)), with: .color(Color(hex: 0x7FD8E0)))
            for x in [42.0, 76.0] {
                let w = Path(ellipseIn: r(x - 6, 61, 12, 12)); clip.fill(w, with: .color(line)); clip.fill(Path(ellipseIn: r(x - 3, 64, 6, 6)), with: .color(.gray))
            }
            clip.draw(Text("ملك الدرفت").font(.custom("Lalezar", size: 13 * u)).foregroundColor(Color(hex: 0xFFC233)), at: p(50, 18))
            clip.draw(Text("🔥").font(.system(size: 12 * u)), at: p(24, 84))
        case .singer:
            // a microphone in a burst of stars and notes
            for i in 0..<10 {
                let a = Double(i) / 10 * 2 * .pi
                var ray = Path(); ray.move(to: p(50, 46)); ray.addLine(to: CGPoint(x: 50 * u + cos(a) * 60 * u, y: 46 * u + sin(a) * 60 * u))
                clip.stroke(ray, with: .color(.white.opacity(0.12)), lineWidth: 6 * u)
            }
            clip.draw(Text("🎤").font(.system(size: 44 * u)), at: p(50, 50))
            clip.draw(Text("✨").font(.system(size: 14 * u)), at: p(24, 30))
            clip.draw(Text("🎵").font(.system(size: 14 * u)), at: p(76, 70))
            clip.draw(Text("نجمة الجيل").font(.custom("Lalezar", size: 12 * u)).foregroundColor(.white), at: p(50, 86))
        case .gamer:
            // a streamer's poster: controller, headset and a red LIVE badge
            clip.draw(Text("🎮").font(.system(size: 40 * u)), at: p(50, 54))
            clip.draw(Text("🎧").font(.system(size: 20 * u)), at: p(74, 30))
            let badge = Path(roundedRect: r(18, 14, 32, 14), cornerRadius: 4 * u)
            clip.fill(badge, with: .color(Color(hex: 0xF0504A)))
            clip.draw(Text("مباشر").font(.custom("Lalezar", size: 10 * u)).foregroundColor(.white), at: p(34, 22))
            clip.draw(Text("ابو قيمز").font(.custom("Lalezar", size: 12 * u)).foregroundColor(Color(hex: 0x7FF5D0)), at: p(50, 84))
        }
        ctx.stroke(card, with: .color(line), lineWidth: 2.6 * u)
        // tape at the top corners
        for (x, a) in [(14.0, -30.0), (86.0, 30.0)] {
            var c = ctx; c.translateBy(x: x * u, y: 6 * u); c.rotate(by: .degrees(a))
            c.fill(Path(CGRect(x: -8 * u, y: -3 * u, width: 16 * u, height: 6 * u)), with: .color(Color(hex: 0xFFF1C2).opacity(0.9)))
        }
    }
}
