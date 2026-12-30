import SwiftUI

/// The room behind the mess. Drawn in code: a wall with an arched window, a floor and a rug, plus a few pieces
/// that make each room itself. You see all of it once the room is tidy.
struct RoomBackdrop: View {
    let style: RoomStyle
    var body: some View {
        Canvas { ctx, size in RoomPainter(ctx: ctx, size: size).paint(style) }
            .drawingGroup()
            .accessibilityHidden(true)
    }
}

struct RoomPainter {
    let ctx: GraphicsContext
    let size: CGSize
    var w: CGFloat { size.width }
    var h: CGFloat { size.height }
    let line = Color(hex: 0x3A2A22)

    func rect(_ x: CGFloat, _ y: CGFloat, _ ww: CGFloat, _ hh: CGFloat) -> CGRect { CGRect(x: x * w, y: y * h, width: ww * w, height: hh * h) }
    func fill(_ p: Path, _ c: Color) { ctx.fill(p, with: .color(c)) }
    func outline(_ p: Path, _ c: Color, _ lw: CGFloat = 3) {
        ctx.fill(p, with: .color(c)); ctx.stroke(p, with: .color(line.opacity(0.85)), lineWidth: lw)
    }

    func paint(_ s: RoomStyle) {
        switch s {
        case .brother:
            wall(Color(hex: 0x4F86D6), pattern: Color.white.opacity(0.08), split: 0.34)
            window(x: 0.08, scene: .city)
            floor(Color(hex: 0xC98B5A), boards: true, top: 0.34)
            pitchRug()
            shelf(x: 0.6, y: 0.1, color: Color(hex: 0x2E5FA8))
        case .sister:
            wall(Color(hex: 0xF5A3C7), pattern: Color.white.opacity(0.14), split: 0.34)
            window(x: 0.56, scene: .day)
            floor(Color(hex: 0xEBCBAA), boards: true, top: 0.34)
            roundRug(Color(hex: 0xB07CE8), Color(hex: 0xD9B8FF))
            fairyLights(y: 0.05)
        case .eid:
            wall(Color(hex: 0x27306F), pattern: Color(hex: 0xFFC233).opacity(0.12), split: 0.36)
            window(x: 0.32, scene: .night)
            garland(y: 0.06)
            floor(Color(hex: 0xC98B5A), boards: true, top: 0.36)
            saduRug(main: Color(hex: 0xB8322F))
        case .kitchen:
            zelligeWall(split: 0.34)
            window(x: 0.62, scene: .day)
            floor(Color(hex: 0xF4EFE6), boards: false, top: 0.34)
            checkerFloor(top: 0.34)
            counter()
        case .kashta:
            desert()
            saduRug(main: Color(hex: 0x9E2B25))
        case .garage:
            wall(Color(hex: 0x737E8E), pattern: Color.white.opacity(0.06), split: 0.36)
            toolBoard()
            floor(Color(hex: 0xB4BAC3), boards: false, top: 0.36)
            oilStains()
            checkerStrip(y: 0.36)
        case .beach:
            beach()
        case .majlis:
            wall(Color(hex: 0xF3E1BD), pattern: Color(hex: 0xC99A52).opacity(0.18), split: 0.36)
            arches(y: 0.02)
            floor(Color(hex: 0xA8322D), boards: false, top: 0.36)
            saduRug(main: Color(hex: 0x8E2622))
            cushionsRow(y: 0.3)
        case .study:
            wall(Color(hex: 0xB9E2C2), pattern: Color.white.opacity(0.14), split: 0.34)
            bookshelf(x: 0.06)
            window(x: 0.6, scene: .day)
            floor(Color(hex: 0xDDB98E), boards: true, top: 0.34)
            roundRug(Color(hex: 0x4E8FD8), Color(hex: 0x8DBDF0))
        case .souq:
            wall(Color(hex: 0xD98A5B), pattern: Color(hex: 0x8C4A2B).opacity(0.14), split: 0.38)
            arches(y: 0.03, color: Color(hex: 0xB86A3E))
            hangingLamps()
            cobbles(top: 0.38)
        }
        vignette()
    }

    // MARK: Pieces

    func wall(_ c: Color, pattern: Color, split: CGFloat) {
        fill(Path(rect(0, 0, 1, split + 0.02)), c)
        var g = ctx
        g.clip(to: Path(rect(0, 0, 1, split)))
        let s: CGFloat = 46
        var y: CGFloat = 12, row = 0
        while y < h * split {
            var x: CGFloat = row % 2 == 0 ? 10 : 10 + s / 2
            while x < w { g.fill(StarPattern.star(center: CGPoint(x: x, y: y), r: 9), with: .color(pattern)); x += s }
            y += s * 0.6; row += 1
        }
        fill(Path(rect(0, split - 0.012, 1, 0.024)), Color(hex: 0xFFF3DA).opacity(0.9))
    }

    func floor(_ c: Color, boards: Bool, top: CGFloat) {
        fill(Path(rect(0, top + 0.01, 1, 1)), c)
        if boards {
            var y = top + 0.06
            while y < 1 {
                fill(Path(rect(0, y, 1, 0.004)), .black.opacity(0.08))
                y += 0.07
            }
        }
        fill(Path(rect(0, top + 0.01, 1, 0.025)), .black.opacity(0.10))
    }

    enum Scene { case day, night, city }

    func window(x: CGFloat, scene: Scene) {
        let r = rect(x, 0.03, 0.3, 0.27)
        var arch = Path()
        arch.move(to: CGPoint(x: r.minX, y: r.maxY))
        arch.addLine(to: CGPoint(x: r.minX, y: r.minY + r.width * 0.5))
        arch.addArc(center: CGPoint(x: r.midX, y: r.minY + r.width * 0.5), radius: r.width / 2, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        arch.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); arch.closeSubpath()
        var g = ctx; g.clip(to: arch)
        switch scene {
        case .day:
            g.fill(Path(r), with: .linearGradient(Gradient(colors: [Color(hex: 0x8ADCF2), Color(hex: 0xD8F4F8)]), startPoint: CGPoint(x: r.midX, y: r.minY), endPoint: CGPoint(x: r.midX, y: r.maxY)))
            g.fill(Path(ellipseIn: CGRect(x: r.maxX - r.width * 0.4, y: r.minY + r.height * 0.18, width: r.width * 0.24, height: r.width * 0.24)), with: .color(Color(hex: 0xFFE27A)))
            var palm = Path(); palm.addRect(CGRect(x: r.minX + r.width * 0.2, y: r.maxY - r.height * 0.45, width: 4, height: r.height * 0.45))
            g.fill(palm, with: .color(Color(hex: 0x8B5A2B)))
            for a in stride(from: -150.0, through: -30, by: 30) {
                var leaf = Path()
                let c = CGPoint(x: r.minX + r.width * 0.2 + 2, y: r.maxY - r.height * 0.45)
                leaf.move(to: c)
                leaf.addQuadCurve(to: CGPoint(x: c.x + cos(a * .pi / 180) * 24, y: c.y + sin(a * .pi / 180) * 14 + 8),
                                  control: CGPoint(x: c.x + cos(a * .pi / 180) * 14, y: c.y + sin(a * .pi / 180) * 16))
                g.stroke(leaf, with: .color(Color(hex: 0x3F9A21)), lineWidth: 5)
            }
        case .night, .city:
            g.fill(Path(r), with: .linearGradient(Gradient(colors: [Color(hex: 0x141A45), Color(hex: 0x3B3F8F)]), startPoint: CGPoint(x: r.midX, y: r.minY), endPoint: CGPoint(x: r.midX, y: r.maxY)))
            var moon = Path(); moon.addEllipse(in: CGRect(x: r.minX + r.width * 0.56, y: r.minY + r.height * 0.14, width: 26, height: 26))
            g.fill(moon, with: .color(Color(hex: 0xFFE27A)))
            g.fill(Path(ellipseIn: CGRect(x: r.minX + r.width * 0.56 + 8, y: r.minY + r.height * 0.14 - 3, width: 24, height: 24)), with: .color(Color(hex: 0x1B2257)))
            for k in 0..<8 {
                g.fill(Path(ellipseIn: CGRect(x: r.minX + CGFloat((k * 37) % 100) / 100 * r.width, y: r.minY + CGFloat((k * 53) % 60) / 100 * r.height, width: 3, height: 3)), with: .color(.white.opacity(0.8)))
            }
            if scene == .city {
                // a skyline with a tall tower
                let base = r.maxY
                for (i, hh) in [0.30, 0.5, 0.36, 0.72, 0.42, 0.28].enumerated() {
                    let bw = r.width / 6
                    let b = CGRect(x: r.minX + CGFloat(i) * bw, y: base - r.height * hh, width: bw - 2, height: r.height * hh)
                    g.fill(Path(b), with: .color(Color(hex: 0x0F143A)))
                    for wy in stride(from: b.minY + 6, to: b.maxY - 4, by: 8) {
                        g.fill(Path(CGRect(x: b.minX + 4, y: wy, width: 3, height: 3)), with: .color(Color(hex: 0xFFD66B).opacity(0.8)))
                    }
                }
            }
        }
        // mashrabiya lattice over the glass
        for k in 1..<4 {
            g.fill(Path(CGRect(x: r.minX + r.width * CGFloat(k) / 4 - 1.5, y: r.minY, width: 3, height: r.height)), with: .color(.white.opacity(0.35)))
        }
        ctx.stroke(arch, with: .color(Color(hex: 0xFFF3DA)), lineWidth: 8)
        ctx.stroke(arch, with: .color(line.opacity(0.85)), lineWidth: 2.5)
    }

    func pitchRug() {
        let r = rect(0.06, 0.44, 0.88, 0.5)
        let p = Path(roundedRect: r, cornerRadius: 18)
        outline(p, Color(hex: 0x3FAE4A))
        var g = ctx; g.clip(to: p)
        for k in 0..<6 where k % 2 == 0 {
            g.fill(Path(CGRect(x: r.minX, y: r.minY + r.height * CGFloat(k) / 6, width: r.width, height: r.height / 6)), with: .color(.white.opacity(0.07)))
        }
        let lw: CGFloat = 3
        g.stroke(Path(r.insetBy(dx: 12, dy: 12)), with: .color(.white.opacity(0.8)), lineWidth: lw)
        var mid = Path(); mid.move(to: CGPoint(x: r.minX + 12, y: r.midY)); mid.addLine(to: CGPoint(x: r.maxX - 12, y: r.midY))
        g.stroke(mid, with: .color(.white.opacity(0.8)), lineWidth: lw)
        g.stroke(Path(ellipseIn: CGRect(x: r.midX - 34, y: r.midY - 34, width: 68, height: 68)), with: .color(.white.opacity(0.8)), lineWidth: lw)
        g.stroke(Path(CGRect(x: r.midX - 50, y: r.minY + 12, width: 100, height: 40)), with: .color(.white.opacity(0.8)), lineWidth: lw)
        g.stroke(Path(CGRect(x: r.midX - 50, y: r.maxY - 52, width: 100, height: 40)), with: .color(.white.opacity(0.8)), lineWidth: lw)
    }

    func roundRug(_ c: Color, _ inner: Color) {
        let r = rect(0.08, 0.46, 0.84, 0.46)
        outline(Path(ellipseIn: r), c)
        fill(Path(ellipseIn: r.insetBy(dx: 22, dy: 18)), inner)
        for k in 0..<14 {
            let a = Double(k) / 14 * 2 * .pi
            let pt = CGPoint(x: r.midX + cos(a) * r.width * 0.44, y: r.midY + sin(a) * r.height * 0.42)
            fill(StarPattern.star(center: pt, r: 5), .white.opacity(0.55))
        }
    }

    /// Sadu: the Bedouin weaving of the Gulf, red with black and white bands of triangles.
    func saduRug(main: Color) {
        let r = rect(0.05, 0.46, 0.9, 0.48)
        let p = Path(roundedRect: r, cornerRadius: 10)
        outline(p, main)
        var g = ctx; g.clip(to: p)
        for band in [r.minY + 10, r.maxY - 30, r.midY - 10] {
            g.fill(Path(CGRect(x: r.minX, y: band, width: r.width, height: 20)), with: .color(Color(hex: 0x1F1A17)))
            var x = r.minX
            var flip = false
            while x < r.maxX {
                var t = Path()
                if flip { t.move(to: CGPoint(x: x, y: band + 2)); t.addLine(to: CGPoint(x: x + 16, y: band + 2)); t.addLine(to: CGPoint(x: x + 8, y: band + 18)) }
                else { t.move(to: CGPoint(x: x, y: band + 18)); t.addLine(to: CGPoint(x: x + 16, y: band + 18)); t.addLine(to: CGPoint(x: x + 8, y: band + 2)) }
                t.closeSubpath()
                g.fill(t, with: .color(flip ? .white : Color(hex: 0xE8B04A)))
                x += 16; flip.toggle()
            }
        }
        // tassels
        for k in 0..<18 {
            let x = r.minX + 8 + CGFloat(k) * (r.width - 16) / 17
            fill(Path(CGRect(x: x - 1.5, y: r.maxY, width: 3, height: 10)), Color(hex: 0xF3E1BD))
            fill(Path(CGRect(x: x - 1.5, y: r.minY - 10, width: 3, height: 10)), Color(hex: 0xF3E1BD))
        }
    }

    func zelligeWall(split: CGFloat) {
        fill(Path(rect(0, 0, 1, split + 0.02)), Color(hex: 0xF6EBD4))
        let s: CGFloat = 26
        var g = ctx; g.clip(to: Path(rect(0, split * 0.45, 1, split * 0.55)))
        var y = h * split * 0.45, row = 0
        while y < h * split {
            var x: CGFloat = row % 2 == 0 ? 0 : s / 2
            while x < w {
                g.fill(Path(roundedRect: CGRect(x: x + 1, y: y + 1, width: s - 2, height: s - 2), cornerRadius: 3), with: .color((row + Int(x / s)) % 3 == 0 ? Color(hex: 0x1FA39C) : Color(hex: 0x6FCFC6)))
                g.fill(StarPattern.star(center: CGPoint(x: x + s / 2, y: y + s / 2), r: 6), with: .color(.white.opacity(0.6)))
                x += s
            }
            y += s; row += 1
        }
    }

    func checkerFloor(top: CGFloat) {
        let s: CGFloat = 44
        var g = ctx; g.clip(to: Path(rect(0, top + 0.012, 1, 1)))
        var y = h * (top + 0.012), row = 0
        while y < h {
            var x: CGFloat = 0, col = 0
            while x < w { if (row + col) % 2 == 0 { g.fill(Path(CGRect(x: x, y: y, width: s, height: s)), with: .color(Color(hex: 0x2E8C86).opacity(0.75))) }; x += s; col += 1 }
            y += s; row += 1
        }
    }

    func counter() {
        let r = rect(0, 0.2, 0.42, 0.16)
        outline(Path(roundedRect: r, cornerRadius: 6), Color(hex: 0xB8794B))
        fill(Path(CGRect(x: r.minX, y: r.minY, width: r.width, height: 8)), Color(hex: 0xF4EFE6))
    }

    func desert() {
        fill(Path(CGRect(origin: .zero, size: size)), Color(hex: 0xF7B267))
        ctx.fill(Path(rect(0, 0, 1, 0.4)), with: .linearGradient(Gradient(colors: [Color(hex: 0xF79D65), Color(hex: 0xFCD9A0)]), startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: 0.4 * h)))
        fill(Path(ellipseIn: CGRect(x: w * 0.66, y: h * 0.06, width: 62, height: 62)), Color(hex: 0xFFE9A6))
        var dune1 = Path(); dune1.move(to: CGPoint(x: 0, y: h * 0.36))
        dune1.addQuadCurve(to: CGPoint(x: w, y: h * 0.3), control: CGPoint(x: w * 0.45, y: h * 0.18)); dune1.addLine(to: CGPoint(x: w, y: h)); dune1.addLine(to: CGPoint(x: 0, y: h)); dune1.closeSubpath()
        fill(dune1, Color(hex: 0xEBA45F))
        var dune2 = Path(); dune2.move(to: CGPoint(x: 0, y: h * 0.44))
        dune2.addQuadCurve(to: CGPoint(x: w, y: h * 0.42), control: CGPoint(x: w * 0.6, y: h * 0.3)); dune2.addLine(to: CGPoint(x: w, y: h)); dune2.addLine(to: CGPoint(x: 0, y: h)); dune2.closeSubpath()
        fill(dune2, Color(hex: 0xF4C27F))
        // a black Bedouin tent
        var tent = Path()
        tent.move(to: CGPoint(x: w * 0.06, y: h * 0.4)); tent.addLine(to: CGPoint(x: w * 0.14, y: h * 0.25)); tent.addLine(to: CGPoint(x: w * 0.3, y: h * 0.28))
        tent.addLine(to: CGPoint(x: w * 0.42, y: h * 0.24)); tent.addLine(to: CGPoint(x: w * 0.5, y: h * 0.4)); tent.closeSubpath()
        outline(tent, Color(hex: 0x2A2320))
        fill(Path(CGRect(x: w * 0.12, y: h * 0.3, width: w * 0.32, height: 6)), Color(hex: 0xB8322F))
    }

    func beach() {
        ctx.fill(Path(rect(0, 0, 1, 0.3)), with: .linearGradient(Gradient(colors: [Color(hex: 0x6FCFE8), Color(hex: 0xC7F0F6)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: 0.3 * h)))
        fill(Path(rect(0, 0.22, 1, 0.12)), Color(hex: 0x1FA3C2))
        for k in 0..<6 { fill(Path(roundedRect: rect(CGFloat(k) * 0.18, 0.25 + CGFloat(k % 2) * 0.03, 0.1, 0.008), cornerRadius: 2), .white.opacity(0.6)) }
        var shore = Path(); shore.move(to: CGPoint(x: 0, y: h * 0.33))
        shore.addQuadCurve(to: CGPoint(x: w, y: h * 0.32), control: CGPoint(x: w * 0.5, y: h * 0.38)); shore.addLine(to: CGPoint(x: w, y: h)); shore.addLine(to: CGPoint(x: 0, y: h)); shore.closeSubpath()
        fill(shore, Color(hex: 0xF8DCA0))
        fill(Path(ellipseIn: CGRect(x: w * 0.74, y: h * 0.03, width: 50, height: 50)), Color(hex: 0xFFE27A))
        let towel = rect(0.12, 0.5, 0.76, 0.4)
        let tp = Path(roundedRect: towel, cornerRadius: 8)
        outline(tp, .white)
        var g = ctx; g.clip(to: tp)
        for k in 0..<8 where k % 2 == 0 { g.fill(Path(CGRect(x: towel.minX + towel.width * CGFloat(k) / 8, y: towel.minY, width: towel.width / 8, height: towel.height)), with: .color(Color(hex: 0xF0504A))) }
    }

    func toolBoard() {
        let r = rect(0.08, 0.05, 0.84, 0.24)
        outline(Path(roundedRect: r, cornerRadius: 6), Color(hex: 0xD9C39A))
        for k in 0..<10 { for j in 0..<4 { fill(Path(ellipseIn: CGRect(x: r.minX + 12 + CGFloat(k) * (r.width - 24) / 9, y: r.minY + 10 + CGFloat(j) * (r.height - 20) / 3, width: 3, height: 3)), .black.opacity(0.25)) } }
        for (k, t) in ["🔧", "🔨", "🪛", "🏁"].enumerated() {
            ctx.draw(Text(t).font(.system(size: 30)), at: CGPoint(x: r.minX + r.width * (0.14 + CGFloat(k) * 0.24), y: r.midY))
        }
    }

    func oilStains() {
        for (x, y, s) in [(0.2, 0.6, 60.0), (0.7, 0.75, 80.0), (0.5, 0.9, 50.0)] {
            fill(Path(ellipseIn: CGRect(x: w * x, y: h * y, width: s, height: s * 0.5)), .black.opacity(0.12))
        }
    }

    func checkerStrip(y: CGFloat) {
        let s: CGFloat = 14
        var x: CGFloat = 0, k = 0
        while x < w {
            fill(Path(CGRect(x: x, y: h * y + 6, width: s, height: s)), k % 2 == 0 ? .black : .white)
            fill(Path(CGRect(x: x, y: h * y + 6 + s, width: s, height: s)), k % 2 == 0 ? .white : .black)
            x += s; k += 1
        }
    }

    func arches(y: CGFloat, color: Color = Color(hex: 0xE2C48C)) {
        for k in 0..<3 {
            let r = rect(0.04 + CGFloat(k) * 0.32, y, 0.28, 0.3)
            var arch = Path()
            arch.move(to: CGPoint(x: r.minX, y: r.maxY))
            arch.addLine(to: CGPoint(x: r.minX, y: r.minY + r.width * 0.45))
            arch.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY), control: CGPoint(x: r.minX, y: r.minY + r.width * 0.05))
            arch.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + r.width * 0.45), control: CGPoint(x: r.maxX, y: r.minY + r.width * 0.05))
            arch.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); arch.closeSubpath()
            outline(arch, color, 2.5)
            fill(StarPattern.star(center: CGPoint(x: r.midX, y: r.minY + r.height * 0.4), r: 12), .white.opacity(0.4))
        }
    }

    func cushionsRow(y: CGFloat) {
        for k in 0..<4 {
            let r = rect(0.02 + CGFloat(k) * 0.25, y, 0.22, 0.07)
            outline(Path(roundedRect: r, cornerRadius: 10), k % 2 == 0 ? Color(hex: 0xC93A33) : Color(hex: 0x1F3F7A), 2.5)
            fill(Path(CGRect(x: r.minX + 6, y: r.midY - 3, width: r.width - 12, height: 6)), Color(hex: 0xF1B84B))
        }
    }

    func bookshelf(x: CGFloat) {
        let r = rect(x, 0.04, 0.42, 0.28)
        outline(Path(roundedRect: r, cornerRadius: 6), Color(hex: 0x9B6B43))
        let colors: [Color] = [Color(hex: 0xF0504A), Color(hex: 0xFFC233), Color(hex: 0x16A6A0), Color(hex: 0x6C3FC6), Color(hex: 0x6BCB3C)]
        for shelf in 0..<3 {
            let sy = r.minY + 6 + CGFloat(shelf) * (r.height - 12) / 3
            var bx = r.minX + 6
            var k = shelf
            while bx < r.maxX - 14 {
                let bw = CGFloat(8 + (k * 5) % 7)
                fill(Path(CGRect(x: bx, y: sy + 4, width: bw, height: (r.height - 12) / 3 - 6)), colors[k % colors.count])
                bx += bw + 2; k += 1
            }
            fill(Path(CGRect(x: r.minX, y: sy + (r.height - 12) / 3 - 2, width: r.width, height: 4)), Color(hex: 0x6E4A2C))
        }
    }

    func shelf(x: CGFloat, y: CGFloat, color: Color) {
        let r = rect(x, y, 0.34, 0.035)
        outline(Path(roundedRect: r, cornerRadius: 4), color)
        ctx.draw(Text("🏆").font(.system(size: 30)), at: CGPoint(x: r.minX + 22, y: r.minY - 16))
        ctx.draw(Text("⚽").font(.system(size: 24)), at: CGPoint(x: r.midX + 10, y: r.minY - 13))
    }

    func fairyLights(y: CGFloat) {
        var wire = Path(); wire.move(to: CGPoint(x: 0, y: h * y))
        wire.addQuadCurve(to: CGPoint(x: w, y: h * y), control: CGPoint(x: w / 2, y: h * y + 40))
        ctx.stroke(wire, with: .color(line.opacity(0.5)), lineWidth: 1.5)
        for k in 1..<10 {
            let t = CGFloat(k) / 10
            let pt = CGPoint(x: w * t, y: h * y + 80 * t * (1 - t))
            fill(Path(ellipseIn: CGRect(x: pt.x - 5, y: pt.y - 2, width: 10, height: 12)), [Color(hex: 0xFFE27A), .white, Color(hex: 0xFFB3D9)][k % 3])
        }
    }

    func garland(y: CGFloat) {
        var wire = Path(); wire.move(to: CGPoint(x: 0, y: h * y))
        wire.addQuadCurve(to: CGPoint(x: w, y: h * y), control: CGPoint(x: w / 2, y: h * y + 50))
        ctx.stroke(wire, with: .color(Color(hex: 0xFFC233)), lineWidth: 2)
        for k in 1..<8 {
            let t = CGFloat(k) / 8
            let pt = CGPoint(x: w * t, y: h * y + 50 * 2 * t * (1 - t))
            if k % 2 == 0 { ctx.draw(Text("🌙").font(.system(size: 20)), at: CGPoint(x: pt.x, y: pt.y + 14)) }
            else { fill(StarPattern.star(center: CGPoint(x: pt.x, y: pt.y + 12), r: 8), Color(hex: 0xFFC233)) }
        }
    }

    func hangingLamps() {
        for k in 0..<4 {
            let x = w * (0.14 + CGFloat(k) * 0.24)
            var cord = Path(); cord.move(to: CGPoint(x: x, y: 0)); cord.addLine(to: CGPoint(x: x, y: h * 0.12))
            ctx.stroke(cord, with: .color(line.opacity(0.6)), lineWidth: 1.5)
            fill(Path(ellipseIn: CGRect(x: x - 22, y: h * 0.12 - 4, width: 44, height: 44)), Color(hex: 0xFFE08A).opacity(0.25))
            outline(Path(ellipseIn: CGRect(x: x - 12, y: h * 0.12, width: 24, height: 28)), [Color(hex: 0x1FA39C), Color(hex: 0xF0504A), Color(hex: 0x6C3FC6), Color(hex: 0xFFC233)][k], 2)
        }
    }

    func cobbles(top: CGFloat) {
        fill(Path(rect(0, top, 1, 1)), Color(hex: 0xE3CBA6))
        var y = h * top + 6, row = 0
        while y < h {
            var x: CGFloat = row % 2 == 0 ? -10 : 8
            while x < w {
                fill(Path(roundedRect: CGRect(x: x, y: y, width: 34, height: 18), cornerRadius: 8), Color(hex: 0xD4B68B))
                x += 38
            }
            y += 22; row += 1
        }
    }

    func vignette() {
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(Gradient(colors: [.clear, .black.opacity(0.18)]),
                                                                                  center: CGPoint(x: w / 2, y: h * 0.55), startRadius: min(w, h) * 0.4, endRadius: max(w, h) * 0.8))
    }
}
