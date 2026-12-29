import SwiftUI

/// Distances your long ways add up to, measured against things people know.
struct Landmark: Identifiable {
    let id: String
    let name: String
    let meters: Double
    let phrase: String          // "the length of Tower Bridge"
    let unit: String            // for "51 × Tower Bridge"

    static let ladder: [Landmark] = [
        .init(id: "bigben", name: "Big Ben", meters: 96, phrase: "the height of Big Ben", unit: "Big Bens"),
        .init(id: "towerbridge", name: "Tower Bridge", meters: 244, phrase: "the length of Tower Bridge", unit: "Tower Bridges"),
        .init(id: "shard", name: "The Shard", meters: 310, phrase: "the height of the Shard", unit: "Shards"),
        .init(id: "eye", name: "London Eye", meters: 424, phrase: "once around the London Eye", unit: "London Eyes"),
        .init(id: "park", name: "Hyde Park", meters: 2_500, phrase: "Hyde Park, end to end", unit: "Hyde Parks"),
        .init(id: "half", name: "Half marathon", meters: 21_097, phrase: "a half marathon", unit: "half marathons"),
        .init(id: "marathon", name: "Marathon", meters: 42_195, phrase: "the London Marathon", unit: "marathons"),
        .init(id: "brighton", name: "London to Brighton", meters: 87_000, phrase: "London to Brighton", unit: "trips to Brighton"),
        .init(id: "paris", name: "London to Paris", meters: 460_000, phrase: "London to Paris", unit: "trips to Paris"),
        .init(id: "britain", name: "Land's End to John o' Groats", meters: 1_407_000, phrase: "the length of Britain", unit: "Britains"),
    ]

    /// The last landmark you've passed and the next one to aim for.
    static func progress(_ meters: Double) -> (passed: Landmark?, next: Landmark?, fraction: Double) {
        let passed = ladder.last { $0.meters <= meters }
        let next = ladder.first { $0.meters > meters }
        let from = passed?.meters ?? 0
        let to = next?.meters ?? (passed?.meters ?? 1)
        return (passed, next, next == nil ? 1 : (meters - from) / max(1, to - from))
    }

    /// "51 × Tower Bridge": the most fun comparison for a distance.
    static func comparison(_ meters: Double) -> (Landmark, Double)? {
        guard meters > 0 else { return nil }
        // the biggest landmark you've done at least once; if none, how much of Big Ben
        if let l = ladder.last(where: { $0.meters <= meters && $0.id != "britain" }) { return (l, meters / l.meters) }
        return (ladder[0], meters / ladder[0].meters)
    }
}

/// Flat, friendly drawings of each landmark (same style as Amble).
struct LandmarkArt: View {
    let id: String
    var body: some View {
        Canvas { ctx, size in
            let u = min(size.width, size.height) / 100
            let ox = (size.width - 100 * u) / 2, oy = (size.height - 100 * u) / 2
            func r(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x: ox + x * u, y: oy + y * u, width: w * u, height: h * u) }
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: ox + x * u, y: oy + y * u) }
            func fill(_ path: Path, _ c: Color) { ctx.fill(path, with: .color(c)) }
            func poly(_ pts: [(Double, Double)], _ c: Color) { var q = Path(); q.addLines(pts.map { p($0.0, $0.1) }); q.closeSubpath(); fill(q, c) }
            let stone = Color(hex: 0xE8C58A), stoneDeep = Color(hex: 0xC99B57), ink = Color(hex: 0x2F3A4A)
            let sky = Color(hex: 0xDDEBF0), water = Color(hex: 0x8DBFD6), green = Color(hex: 0x7DBB5E), greenDeep = Color(hex: 0x5B9A45)
            let gold = Color(hex: 0xF5B92E), red = Color(hex: 0xE4572E), glass = Color(hex: 0x9CC3DA), glassDeep = Color(hex: 0x6E9DBB)

            fill(Path(ellipseIn: r(4, 4, 92, 92)), sky)
            switch id {
            case "bigben":
                fill(Path(r(40, 30, 20, 62)), stone)
                fill(Path(r(52, 30, 8, 62)), stoneDeep)
                poly([(38, 30), (62, 30), (50, 8)], Color(hex: 0x4D5A6B))
                fill(Path(r(48.5, 3, 3, 7)), gold)
                fill(Path(ellipseIn: r(42, 36, 16, 16)), .white)
                fill(Path(ellipseIn: r(42, 36, 16, 16)).strokedPath(.init(lineWidth: 2 * u)), gold)
                var hands = Path(); hands.move(to: p(50, 44)); hands.addLine(to: p(50, 39)); hands.move(to: p(50, 44)); hands.addLine(to: p(54, 46))
                ctx.stroke(hands, with: .color(ink), style: .init(lineWidth: 1.6 * u, lineCap: .round))
                for y in stride(from: 58.0, to: 88, by: 8) { fill(Path(r(44, y, 3, 5)), stoneDeep); fill(Path(r(53, y, 3, 5)), Color(hex: 0xA97E40)) }
            case "towerbridge":
                fill(Path(r(4, 70, 92, 26)), water)
                for x in [20.0, 62.0] {
                    fill(Path(r(x, 34, 18, 46)), stone)
                    fill(Path(r(x + 12, 34, 6, 46)), stoneDeep)
                    poly([(x - 1, 34), (x + 19, 34), (x + 9, 20)], Color(hex: 0x4D5A6B))
                    fill(Path(r(x + 6, 46, 6, 10)), Color(hex: 0x4D5A6B))
                }
                fill(Path(r(38, 36, 24, 5)), Color(hex: 0x5C9BD1))
                fill(Path(r(10, 62, 80, 5)), Color(hex: 0x5C9BD1))
                var cable = Path(); cable.move(to: p(4, 50)); cable.addQuadCurve(to: p(20, 38), control: p(14, 58))
                cable.move(to: p(96, 50)); cable.addQuadCurve(to: p(80, 38), control: p(86, 58))
                ctx.stroke(cable, with: .color(Color(hex: 0x5C9BD1)), lineWidth: 2.5 * u)
            case "shard":
                poly([(30, 92), (50, 6), (70, 92)], glass)
                poly([(50, 6), (70, 92), (52, 92)], glassDeep)
                for y in stride(from: 30.0, to: 90, by: 9) {
                    var l = Path(); l.move(to: p(50 - (y - 6) * 0.22, y)); l.addLine(to: p(50 + (y - 6) * 0.22, y))
                    ctx.stroke(l, with: .color(.white.opacity(0.5)), lineWidth: 1 * u)
                }
            case "eye":
                fill(Path(r(4, 82, 92, 14)), water)
                ctx.stroke(Path(ellipseIn: r(18, 12, 64, 64)), with: .color(.white), lineWidth: 4 * u)
                ctx.stroke(Path(ellipseIn: r(18, 12, 64, 64)), with: .color(Color(hex: 0x6C7A8C)), lineWidth: 1.6 * u)
                for k in 0..<12 {
                    let a = Double(k) / 12 * 2 * .pi
                    var s = Path(); s.move(to: p(50, 44)); s.addLine(to: p(50 + cos(a) * 32, 44 + sin(a) * 32))
                    ctx.stroke(s, with: .color(Color(hex: 0x9AA6B4)), lineWidth: 0.8 * u)
                    fill(Path(ellipseIn: r(50 + cos(a) * 32 - 3, 44 + sin(a) * 32 - 2.5, 6, 5)), k % 3 == 0 ? red : Color(hex: 0x5C9BD1))
                }
                var legs = Path(); legs.move(to: p(36, 84)); legs.addLine(to: p(50, 44)); legs.addLine(to: p(64, 84))
                ctx.stroke(legs, with: .color(Color(hex: 0x6C7A8C)), style: .init(lineWidth: 2.5 * u, lineCap: .round))
                fill(Path(ellipseIn: r(46, 40, 8, 8)), Color(hex: 0x6C7A8C))
            case "park":
                fill(Path(ellipseIn: r(4, 56, 92, 40)), green)
                for (x, y, s) in [(26.0, 30.0, 26.0), (52.0, 22.0, 32.0), (72.0, 36.0, 22.0)] {
                    fill(Path(r(x + s / 2 - 2, y + s - 4, 4, 18)), Color(hex: 0x8A5A3B))
                    fill(Path(ellipseIn: r(x, y, s, s)), greenDeep)
                    fill(Path(ellipseIn: r(x + s * 0.15, y + s * 0.08, s * 0.6, s * 0.55)), green)
                }
                var path = Path(); path.move(to: p(14, 90)); path.addQuadCurve(to: p(86, 74), control: p(50, 66))
                ctx.stroke(path, with: .color(Color(hex: 0xF3E3C3)), style: .init(lineWidth: 4 * u, lineCap: .round))
            case "half", "marathon":
                poly([(36, 6), (48, 6), (54, 40), (42, 40)], Color(hex: 0x5C9BD1))
                poly([(64, 6), (52, 6), (46, 40), (58, 40)], red)
                fill(Path(ellipseIn: r(26, 34, 48, 48)), gold)
                fill(Path(ellipseIn: r(32, 40, 36, 36)), Color(hex: 0xFFD45C))
                ctx.draw(Text(id == "half" ? "21" : "42").font(.system(size: 17 * u, weight: .heavy, design: .rounded)).foregroundColor(Color(hex: 0xB07A10)), at: p(50, 58))
            case "brighton":
                fill(Path(r(4, 62, 92, 34)), water)
                fill(Path(ellipseIn: r(58, 18, 22, 22)), gold)
                fill(Path(r(8, 56, 70, 5)), Color(hex: 0xF3F1EC))
                for x in stride(from: 12.0, to: 78, by: 11) { fill(Path(r(x, 61, 2.5, 22)), Color(hex: 0x9AA6B4)) }
                fill(Path(r(56, 44, 18, 12)), .white)
                poly([(54, 44), (76, 44), (65, 34)], red)
                var gull = Path(); gull.move(to: p(22, 30)); gull.addQuadCurve(to: p(30, 30), control: p(26, 24)); gull.addQuadCurve(to: p(38, 30), control: p(34, 24))
                ctx.stroke(gull, with: .color(ink), style: .init(lineWidth: 2 * u, lineCap: .round))
            case "paris":
                poly([(30, 94), (47, 10), (53, 10), (70, 94), (60, 94), (50, 52), (40, 94)], Color(hex: 0x8C6A4F))
                fill(Path(r(36, 60, 28, 4)), Color(hex: 0x6E523C))
                fill(Path(r(42, 36, 16, 3)), Color(hex: 0x6E523C))
                fill(Path(r(49, 3, 2, 8)), Color(hex: 0x6E523C))
            default: // britain: hills and a flag
                poly([(4, 90), (30, 44), (52, 90)], green)
                poly([(36, 90), (64, 30), (96, 90)], greenDeep)
                poly([(56, 46), (64, 30), (72, 46)], .white)
                fill(Path(r(63, 10, 2, 22)), ink)
                poly([(65, 10), (82, 15), (65, 20)], red)
            }
        }
        .accessibilityHidden(true)
    }
}
