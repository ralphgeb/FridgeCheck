import Foundation
import CoreGraphics

// MARK: - Rooms

struct Room: Identifiable {
    let id: Int
    let nameAr: String
    let subtitleAr: String
    let nameEn: String
    let subtitleEn: String
    var name: String { t(nameAr, nameEn) }
    var subtitle: String { t(subtitleAr, subtitleEn) }
    let art: String             // picture and spots: room_<art>.jpg / .json
    let cats: [String]          // the kinds of things that get left lying around in it
    var late: [String] = []     // kinds that only join as the levels get harder (bottles, food, ice cream...)
    var own: [String] = []      // kinds that belong to this room and are always there (soap in the bathroom)
}

enum Rooms {
    static let all: [Room] = [
        Room(id: 3, nameAr: "الديوانية", subtitleAr: "جلسة عربية ودلّة قهوة", nameEn: "Diwaniya", subtitleEn: "Floor seats and a coffee dallah", art: "diwan",
             cats: ["drinks", "fruit", "glasses", "electronics", "book", "clock", "cap", "playthings", "toy", "slippers", "bag", "plant", "mug", "pastry", "candle", "remote", "juice"], late: ["food", "icecream", "bottle"], own: ["pastry"]),
        Room(id: 0, nameAr: "المجلس", subtitleAr: "كنب وطاولة ودلة قهوة", nameEn: "Majlis", subtitleEn: "Sofa, table and Arabic coffee", art: "living",
             cats: ["fruit", "plant", "toy", "electronics", "clock", "book", "drinks", "glasses", "playthings", "slippers", "bag", "cap", "mug", "candle", "bowl", "remote", "juice"], late: ["food", "icecream", "bottle"], own: ["mug"]),
        Room(id: 1, nameAr: "غرفة الأخو", subtitleAr: "كورة وبلايستيشن وفوضى!", nameEn: "Brother's Room", subtitleEn: "Football, games and chaos!", art: "brother",
             cats: ["clothes", "cap", "ball", "shoes", "packs", "electronics", "clock", "book", "glasses", "drinks", "playthings", "fruit", "pencil", "socks", "pjboy", "pants", "hoodie"], late: ["bottle", "food", "icecream"], own: ["pjboy"]),
        Room(id: 2, nameAr: "غرفة الأخت", subtitleAr: "روج ودباديب وشموع", nameEn: "Sister's Room", subtitleEn: "Lipstick, teddies and candles", art: "sister",
             cats: ["tees", "slippers", "bag", "toy", "plant", "book", "clock", "glasses", "fruit", "drinks", "electronics", "candle", "pencil", "socks", "pjgirl", "hoodie"], late: ["icecream", "bottle", "food"], own: ["pjgirl"]),
        Room(id: 4, nameAr: "المطبخ", subtitleAr: "زليج ودلّة وريحة قهوة", nameEn: "Kitchen", subtitleEn: "Tiles, dallah and fresh coffee", art: "kitchen",
             cats: ["fruit", "drinks", "plant", "clock", "glasses", "book", "electronics", "playthings", "toy", "bag", "cap", "slippers", "appliance", "mug", "bowl", "pastry", "towel", "utensil", "juice"], late: ["food", "cleaning", "icecream", "bottle"], own: ["appliance", "utensil"]),
        Room(id: 5, nameAr: "الحوش", subtitleAr: "نافورة ونخلة ولعب برّا", nameEn: "Courtyard", subtitleEn: "Fountain, palm tree and outdoor play", art: "courtyard",
             cats: ["ball", "shoes", "cap", "playthings", "toy", "plant", "drinks", "fruit", "glasses", "clothes", "book", "electronics", "mug", "bowl", "juice"], late: ["bottle", "icecream", "beach"]),
        Room(id: 6, nameAr: "غرفة النوم", subtitleAr: "سرير كبير ومندوس ولحاف نجوم", nameEn: "Bedroom", subtitleEn: "Big bed, mandoos and a starry quilt", art: "bedroom",
             cats: ["clock", "glasses", "book", "fruit", "drinks", "plant", "slippers", "bag", "toy", "electronics", "tees", "cap", "socks", "candle", "pencil", "remote", "hoodie", "pants"], late: ["bottle", "icecream", "food"], own: ["socks"]),
        Room(id: 7, nameAr: "البحر", subtitleAr: "برج المنقذ وشمسية وقلعة رمل", nameEn: "Beach", subtitleEn: "Lifeguard tower, umbrella and sandcastle", art: "beach",
             cats: ["ball", "cap", "drinks", "fruit", "glasses", "toy", "playthings", "slippers", "book", "electronics", "shoes", "bag", "bowl", "juice"], late: ["beach", "icecream", "bottle", "food"]),
        Room(id: 8, nameAr: "الحمّام", subtitleAr: "بانيو وفقاعات وزليج", nameEn: "Bathroom", subtitleEn: "Bathtub, bubbles and tiles", art: "bathroom",
             cats: ["toy", "playthings", "glasses", "drinks", "fruit", "book", "clock", "plant", "tees", "slippers", "electronics", "cap", "soap", "candle", "socks", "towel"], late: ["cleaning", "bottle"], own: ["soap"]),
        Room(id: 9, nameAr: "الليوان", subtitleAr: "باب خشب وفوانيس وصينية نحاس", nameEn: "Liwan", subtitleEn: "Carved door, lanterns and a brass tray", art: "liwan",
             cats: ["book", "drinks", "fruit", "glasses", "clock", "slippers", "bag", "toy", "playthings", "electronics", "cap", "plant", "mug", "candle", "bowl", "pastry", "remote", "juice"], late: ["food", "icecream", "bottle"], own: ["mug"]),
    ]
    static let levelsPerRoom = 5        // every fifth level is a hard one (the rooms themselves change every level)
    /// Every level is in a different room, round and round in this order (room ids): the liwan, kitchen, diwan, bedroom,
    /// bathroom, sister's room, brother's room, beach, majlis, courtyard.
    static let order = [9, 4, 3, 6, 8, 2, 1, 7, 0, 5]
    static func room(forLevel index: Int) -> Room {
        let id = order[index % order.count]
        return all.first { $0.id == id }!
    }
}

// MARK: - A level, generated from its number

struct BasketSpec: Equatable { let kind: String; let need: Int }

struct PileItem: Identifiable, Equatable {
    let id: Int
    let kind: String            // its category (what the baskets ask for)
    let art: String             // which drawing
    let pos: CGPoint            // where its base point sits on the room picture (picture points)
    let order: Int              // drawing order: higher is in front
    let flip: Bool              // drawn mirrored
    let under: Int?             // the item it is resting on, if it's piled on something
    var tilt: Double = 0        // turned a little (degrees), like it was dropped there
}

struct Level {
    let index: Int
    let room: Room
    let hard: Bool
    let baskets: [BasketSpec]
    let items: [PileItem]
    /// Tray spaces open at the start; up to `trayMax` with ads (and one more with the booster).
    let trayCap = 4
    static let trayMax = 7

    /// The part of the room picture between the top bar and the tray (fractions of its height).
    static let bandTop: CGFloat = 0.15, bandBottom: CGFloat = 0.77

    /// Level `index` (0-based), always the same for the same number. A few layouts are tried until
    /// one that can be won without boosters turns up.
    /// Packed levels take a second or two to build, so the next one is built ahead (on the home and win screens).
    @MainActor static var built: [Int: Level] = [:]
    @MainActor static func make(_ index: Int) -> Level {
        if let l = built[index] { return l }
        let l = build(index)
        if !Demo.args.contains("-check") { built[index] = l }
        return l
    }
    @MainActor static func prepare(_ index: Int) {
        guard built[index] == nil, !Demo.args.contains("-check") else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { if built[index] == nil { built[index] = build(index) } }
    }
    @MainActor static func build(_ index: Int) -> Level {
        // a smaller room holds less: if no layout can be won, try again with one kind fewer
        for fewer in 0...12 {
            for salt in 0..<(fewer == 0 ? 24 : 12) {
                let l = generate(index, salt: UInt64(salt + fewer * 100), fewer: fewer)
                if LevelCheck.play(l).0 { return l }
            }
        }
        return generate(index, salt: 0, fewer: 12)
    }

    @MainActor static func generate(_ index: Int, salt: UInt64, fewer: Int = 0) -> Level {
        let room = Rooms.room(forLevel: index)
        let hard = Level.isHard(index)
        var rng = SplitMix(seed: UInt64(index) &* 0x9E3779B97F4A7C15 &+ 77 &+ salt &* 0xD1B54A32D192ED03)
        let store = ArtStore.shared
        let (_, info) = store.room(room.art)
        func rand() -> CGFloat { CGFloat(rng.next() % 10_000) / 10_000 }
        // how hard: level 1 is the tutorial, then it jumps straight in (level 2 already has ten kinds)
        let d = index == 0 ? 0 : index + 24

        // which kinds, one box each asking for six of them, all different designs (one games console of each make, not three)
        let nCats = d == 0 ? 2 : max(4, min(room.cats.count + 1, 13 + d / 8 + (hard ? 1 : 0)) - fewer)
        // the later kinds come in as the game gets harder: one from level 16, two from 31, and so on,
        // plus one more on each room's hard level
        let lateCount = d == 0 ? 0 : min(room.late.count, index / 15 + (hard ? 1 : 0), nCats - 2)
        var late: [String] = []
        if lateCount > 0 { late = Array(room.late.shuffled(using: &rng).prefix(lateCount)) }
        // the room's own kinds always come (after the tutorial), then the rest at random
        let own = d == 0 ? [] : Array(room.own.prefix(max(0, nCats - late.count)))
        let cats = late + own + Array(room.cats.filter { !own.contains($0) }.shuffled(using: &rng).prefix(nCats - late.count - own.count))
        // packed rooms (Ralph: "go crazy"): most kinds get a second box later on, so the room holds almost twice as much
        let again = d == 0 ? [] : Array(cats.shuffled(using: &rng).prefix(Int(Double(cats.count) * 0.8)))
        var baskets = (cats + again).map { BasketSpec(kind: $0, need: 6) }
        baskets.shuffle(using: &rng)

        // every item: six different designs of each kind. Things for the last boxes are laid down first
        // (the bottom of the mess); things for the first boxes go on top, so clearing them uncovers the rest.
        var keyed: [((String, String), CGFloat)] = []
        for (bi, b) in baskets.enumerated() {
            let designs = (store.variants[b.kind] ?? [b.kind]).shuffled(using: &rng)
            for i in 0..<b.need {
                keyed.append(((b.kind, designs[i % designs.count]), CGFloat(bi) + CGFloat(rng.next() % 1000) / 1000 * 2.2))
            }
        }
        let wanted = keyed.sorted { $0.1 > $1.1 }.map(\.0)

        // ---- laying things out ----
        // Each spot is a strip (or a few rows) on a surface, lined up with one wall. Things go in a row
        // along it, side by side and touching a little. When the rows are full, more things get piled on the
        // soft flat ones (blankets, clothes, books...) and squeezed in front of others, so there are layers.
        let k = info.itemScale
        struct P3 { var x, y, z: CGFloat }
        struct Placed { let cat, art: String; let p: P3; let flip: Bool; let under: Int?; let level: Int; let root: CGFloat; let spot: Int; var tilt: Double = 0 }
        var placed: [Placed] = []
        var stackTop: [Int: Int] = [:]          // item → how many things are piled on it
        func picture(_ p: P3) -> CGPoint { info.picture(x: p.x, y: p.y, z: p.z) }
        func inBand(_ p: P3, _ art: ItemArt) -> Bool {
            let q = picture(p)
            let top = q.y - art.anchor.y * k * info.zoom
            return q.y > info.h * (bandTop + 0.03) && q.y < info.h * bandBottom && top > info.h * (bandTop - 0.02)
                && q.x > 20 && q.x < info.w - 20
        }
        func length(_ art: ItemArt) -> CGFloat { art.size.width * k * 0.62 }
        func rect(_ p: P3, _ art: ItemArt) -> CGRect {
            let q = picture(p), z = info.zoom * k
            return CGRect(x: q.x - art.anchor.x * z, y: q.y - art.anchor.y * z, width: art.size.width * z, height: art.size.height * z)
        }
        func overlapShare(_ a: CGRect, _ b: CGRect) -> CGFloat {
            let i = a.intersection(b)
            guard !i.isNull, i.width > 0, i.height > 0 else { return 0 }
            return i.width * i.height / max(1, min(a.width * a.height, b.width * b.height))
        }

        // ---- placing things like a person tidying a set, not tipping out a bag ----
        // Every surface gets its share. Each thing goes where there is most room (the best of a few tries),
        // so things sit side by side, just touching. Then the top layer: one small thing resting on one bigger
        // flat thing (a game on a blanket), or tucked partly behind a neighbour. Never piles three high.
        func radius(_ art: ItemArt) -> CGFloat { length(art) / 2 }
        let floorOnly: Set<String> = ["plant", "shoes", "slippers", "packs"]
        // things that look silly on a bed, pillow or sofa seat
        let notSoft: Set<String> = ["appliance", "utensil", "bowl", "cleaning", "food", "pastry", "juice", "soap", "plant"]
        func softSpot(_ S: Surface) -> Bool { ["bed", "pillow", "seat", "sofa", "seatL", "seatR", "back"].contains(S.name) }
        func fits(_ S: Surface, _ art: ItemArt) -> Bool {
            if S.maxW > 0 && art.size.width * k > S.maxW { return false }
            if S.maxH > 0 && art.size.height * k > S.maxH { return false }
            if S.small && max(art.size.width, art.size.height) * k > 30 { return false }
            return true
        }
        let usable = info.surfaces.indices.filter { si in
            let S = info.surfaces[si]
            let mid = picture(P3(x: (S.x0 + S.x1) / 2, y: (S.y0 + S.y1) / 2, z: S.z))
            return index != 0 || abs(mid.x - info.w / 2) < info.w * 0.2
        }
        let area = usable.map { si -> CGFloat in let S = info.surfaces[si]; return max(40, (S.x1 - S.x0) * (S.y1 - S.y0)) }
        let totalArea = area.reduce(0, +)
        func pickSurface() -> Int {
            var t = rand() * totalArea
            for (n, si) in usable.enumerated() { t -= area[n]; if t <= 0 { return si } }
            return usable.last ?? 0
        }
        // would this thing, standing here, show on top of furniture that is really in front of it (or over it)?
        func cross(_ o: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat { (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x) }
        func hull(_ pts: [CGPoint]) -> [CGPoint] {
            let ps = pts.sorted { $0.x == $1.x ? $0.y < $1.y : $0.x < $1.x }
            var lo: [CGPoint] = [], up: [CGPoint] = []
            for p in ps { while lo.count >= 2 && cross(lo[lo.count - 2], lo[lo.count - 1], p) <= 0 { lo.removeLast() }; lo.append(p) }
            for p in ps.reversed() { while up.count >= 2 && cross(up[up.count - 2], up[up.count - 1], p) <= 0 { up.removeLast() }; up.append(p) }
            return Array(lo.dropLast() + up.dropLast())
        }
        let blockHulls = info.blocks.map { b -> [CGPoint] in
            var pts: [CGPoint] = []
            for x in [b.x0, b.x1] { for y in [b.y0, b.y1] { for z in [b.bottom, b.top] { pts.append(info.picture(x: x, y: y, z: z)) } } }
            return hull(pts)
        }
        func inside(_ p: CGPoint, _ h: [CGPoint]) -> Bool {
            guard h.count >= 3 else { return false }
            for i in h.indices where cross(h[i], h[(i + 1) % h.count], p) < 0 { return false }
            return true
        }
        func hidden(_ p: P3, _ art: ItemArt, cubby: Bool) -> Bool {
            if cubby { return false }
            let q = picture(p), z = info.zoom * k
            let w = art.size.width * z, h = art.size.height * z
            let left = q.x - art.anchor.x * z, top = q.y - art.anchor.y * z
            for (i, b) in info.blocks.enumerated() {
                // only furniture this thing is behind or under, and not the furniture it is standing on
                guard p.z < b.top - 1, p.x < b.x1, p.y < b.y1 else { continue }
                // the room is one flat picture, so a thing drawn over furniture that is really in front of it looks wrong:
                // no solid part of it may reach into that furniture at all
                for gx in 0..<8 { for gy in 0..<8 {
                    let fx = (CGFloat(gx) + 0.5) / 8, fy = (CGFloat(gy) + 0.5) / 8
                    guard art.solid(at: CGPoint(x: art.size.width * fx, y: art.size.height * fy)) else { continue }
                    if inside(CGPoint(x: left + w * fx, y: top + h * fy), blockHulls[i]) { return true }
                } }
            }
            return false
        }
        // the most open place for this thing; nil if it would overlap its neighbours by more than `overlap` (0...1 of its size)
        func openPlace(_ art: ItemArt, _ kind: String, overlap: CGFloat, nestle: CGFloat) -> (P3, Int)? {
            // `nestle` is how far into its neighbours a thing likes to sit: 0 touching, 0.5 half over one (a heap)
            let r = radius(art)
            var best: (P3, Int, CGFloat, CGFloat)? = nil
            for _ in 0..<40 {
                let si = pickSurface()
                let S = info.surfaces[si]
                guard fits(S, art) else { continue }
                // big standing things live on the floor (a plant on the sofa cushion looks wrong)
                if floorOnly.contains(kind) && S.z > 8 { continue }
                if notSoft.contains(kind) && softSpot(S) { continue }
                if S.maxW > 0 && placed.contains(where: { $0.spot == si }) { continue }
                let m: CGFloat = S.small || S.maxW > 0 ? 0 : min(r * 0.5, 6)
                let p = P3(x: S.x0 + m + rand() * max(0, S.x1 - S.x0 - 2 * m),
                           y: S.y0 + m + rand() * max(0, S.y1 - S.y0 - 2 * m), z: S.z)
                guard inBand(p, art), !hidden(p, art, cubby: S.maxW > 0) else { continue }
                // a heap comes apart in box order: things placed later (for earlier boxes) must land in front of
                // whatever they overlap, never tucked behind it, or they'd be buried under things needed later
                let me = rect(p, art)
                if placed.contains(where: { q in
                    q.root > p.x + p.y - 0.5 && overlapShare(me, rect(q.p, store.item(q.art))) > 0.06
                }) { continue }
                var gap = CGFloat.infinity      // room left before touching the nearest neighbour, as a share of this thing's size
                for q in placed where q.level == 0 && abs(q.p.z - p.z) < 15 {
                    let d = hypot(q.p.x - p.x, q.p.y - p.y) - (r + radius(store.item(q.art)))
                    gap = min(gap, d / r)
                }
                // things of a kind are spread around the room, not lined up together
                var apart: CGFloat = 1
                for q in placed where q.cat == kind { apart = min(apart, hypot(q.p.x - p.x, q.p.y - p.y) / 90) }
                // the most open place wins, but `nestle` lets things sit that much closer (overlapping a little),
                // so the room fills up like a real mess while most things still show
                let open = gap == .infinity ? 1.5 : gap
                let score = -abs(open + nestle) * 1.5 + apart * 0.8
                if best == nil || score > best!.3 { best = (p, si, gap, score) }
            }
            guard let b = best, b.2 >= -overlap else { return nil }
            return (b.0, b.1)
        }
        func flipFor(_ S: Surface) -> Bool { S.small || S.maxW > 0 ? S.axis == "y" : rng.next() % 2 == 0 }
        // things lying flat can be turned a little, as if dropped; standing ones only a touch
        func tiltFor(_ kind: String) -> Double {
            let flat: Set<String> = ["book", "clothes", "tees", "glasses", "slippers", "shoes", "cap", "bag", "packs"]
            let most: Double = flat.contains(kind) ? 16 : 5
            return Double(rand() * 2 - 1) * most
        }

        var left: [(String, String)] = []
        // the bottom layer: the things for the last boxes, each in the most open place
        let firstCount = d == 0 ? wanted.count : Int(CGFloat(wanted.count) * 0.5)
        for (n, w) in wanted.enumerated() {
            guard n < firstCount else { left.append(w); continue }
            let art = store.item(w.1)
            if let (p, si) = openPlace(art, w.0, overlap: 0.6, nestle: d == 0 ? -0.3 : 0.1) {
                placed.append(Placed(cat: w.0, art: w.1, p: p, flip: flipFor(info.surfaces[si]), under: nil, level: 0, root: p.x + p.y, spot: si, tilt: tiltFor(w.0)))
            } else {
                left.append(w)
            }
        }
        // the top layer: the things for the first boxes come out last, so they end up on top
        left.reverse()
        while let w = left.popLast() {
            let art = store.item(w.1)
            let bases = placed.indices.filter { b in
                let a = store.item(placed[b].art), S = info.surfaces[placed[b].spot]
                // only on something flat and bigger than itself (a game can go on a blanket, never a blanket on a game)
                if floorOnly.contains(w.0) && S.z > 8 { return false }
                if notSoft.contains(w.0) && softSpot(S) { return false }
                return a.thickness > 0 && a.size.width >= art.size.width * 0.95 && (stackTop[b] ?? 0) == 0
                    && placed[b].level < 2 && !S.small && S.maxW == 0
            }
            if !bases.isEmpty && rand() < 0.85 {
                let b = bases[Int(rng.next() % UInt64(bases.count))]
                let base = placed[b], ba = store.item(base.art)
                let S = info.surfaces[base.spot]
                let shift = (rand() - 0.5) * length(ba) * 0.3
                var p = base.p
                if S.axis == "y" { p.y += shift } else { p.x += shift }
                p.z += ba.thickness * k
                let me = rect(p, art)
                let buried = placed.indices.contains { q in
                    q != b && placed[q].root > base.root + 0.5 && overlapShare(me, rect(placed[q].p, store.item(placed[q].art))) > 0.06
                }
                if inBand(p, art) && !buried {
                    stackTop[b] = 1
                    placed.append(Placed(cat: w.0, art: w.1, p: p, flip: rng.next() % 2 == 0, under: b, level: base.level + 1, root: base.root, spot: base.spot, tilt: tiltFor(w.0)))
                    continue
                }
            }
            // tucked in among the others, overlapping a neighbour a little so one hides part of the other
            if let (p, si) = openPlace(art, w.0, overlap: 1.1, nestle: 0.55) {
                placed.append(Placed(cat: w.0, art: w.1, p: p, flip: flipFor(info.surfaces[si]), under: nil, level: 0, root: p.x + p.y, spot: si, tilt: tiltFor(w.0)))
            }
            // otherwise it's left out (its box only asks for what's there)
        }

        // things nearer the viewer are drawn later; a pile is drawn bottom to top
        let sorted = placed.indices.sorted { a, b in
            let A = placed[a], B = placed[b]
            if abs(A.root - B.root) > 0.01 { return A.root < B.root }
            if A.level != B.level { return A.level < B.level }
            return (A.p.x + A.p.y) < (B.p.x + B.p.y)
        }
        var newIndex = [Int: Int]()
        for (n, i) in sorted.enumerated() { newIndex[i] = n }
        let items = sorted.enumerated().map { n, i in
            let e = placed[i]
            return PileItem(id: n, kind: e.cat, art: e.art, pos: info.picture(x: e.p.x, y: e.p.y, z: e.p.z), order: n, flip: e.flip,
                            under: e.under.flatMap { newIndex[$0] }, tilt: e.tilt)
        }
        // only boxes for what made it into the room (a crowded room can leave a few things out)
        var have = Dictionary(grouping: items, by: \.kind).mapValues(\.count)
        var kept: [BasketSpec] = []
        for b in baskets {
            let n = have[b.kind] ?? 0
            // a crowded room may fit only five: the box then asks for five
            if n >= 3 { let need = min(n, b.need); kept.append(BasketSpec(kind: b.kind, need: need)); have[b.kind] = n - need }
        }
        var trimmed = items
        // drop leftovers that no box asks for
        for (kind, extra) in have where extra > 0 {
            var drop = extra
            for it in trimmed.reversed() where it.kind == kind && drop > 0 && !trimmed.contains(where: { $0.under == it.id }) {
                trimmed.removeAll { $0.id == it.id }
                drop -= 1
            }
        }
        let remap = Dictionary(uniqueKeysWithValues: trimmed.enumerated().map { ($1.id, $0) })
        let final = trimmed.enumerated().map { n, it in
            PileItem(id: n, kind: it.kind, art: it.art, pos: it.pos, order: n, flip: it.flip, under: it.under.flatMap { remap[$0] }, tilt: it.tilt)
        }
        return Level(index: index, room: room, hard: hard, baskets: kept, items: final)
    }
}

// MARK: - The rules

struct Basket: Equatable {
    var spec: BasketSpec
    var have = 0
    var incoming = 0
    var closing = false
    var full: Bool { have + incoming >= spec.need }
}

enum Destination: Equatable { case basket(Int), tray }

struct Board {
    var items: [PileItem]
    var present: [Bool]
    var slots: [Basket?]
    var queue: [BasketSpec]
    var tray: [Int] = []              // item ids, in display order
    var trayIncoming = 0
    var trayCap: Int
    var blockers: [[Int]] = []        // for each item, the things lying over it
    var thirdLocked: Bool             // the third basket opens after watching an ad

    /// Nothing is lying on top of it.
    func free(_ i: Int) -> Bool { i >= blockers.count || blockers[i].allSatisfy { !present[$0] } }

    init(_ level: Level) {
        items = level.items
        present = Array(repeating: true, count: level.items.count)
        // two baskets open; the third waits behind a lock (the tutorial only has two kinds)
        thirdLocked = level.baskets.count > 2
        let first = level.baskets.prefix(2).map { Basket(spec: $0) }
        slots = first + Array(repeating: nil, count: 3 - first.count)
        queue = Array(level.baskets.dropFirst(2))
        trayCap = level.trayCap
    }

    /// Opens the locked basket: it takes the next box in line. Returns the tray items that fly into it.
    mutating func unlockThird() -> [Int] {
        guard thirdLocked else { return [] }
        thirdLocked = false
        guard slots[2] == nil, !queue.isEmpty else { return [] }
        return replace(2)
    }

    var cleared: Bool { slots.allSatisfy { $0 == nil } && queue.isEmpty }

    /// Puts the last `n` things in the tray back where they were lying. Returns them.
    mutating func giveBack(_ n: Int) -> [Int] {
        let back = Array(tray.suffix(n))
        tray.removeAll { back.contains($0) }
        return back
    }

    /// Where a picked-up item goes: a basket that wants it, or the tray. Reserves the space.
    mutating func route(_ kind: String) -> Destination? {
        if let s = slots.indices.first(where: { slots[$0]?.spec.kind == kind && slots[$0]?.closing == false && slots[$0]?.full == false }) {
            slots[s]!.incoming += 1
            return .basket(s)
        }
        guard tray.count + trayIncoming < trayCap else { return nil }
        trayIncoming += 1
        return .tray
    }

    /// Returns true when this landing filled the basket.
    mutating func land(inBasket s: Int) -> Bool {
        slots[s]!.incoming -= 1
        slots[s]!.have += 1
        if slots[s]!.have >= slots[s]!.spec.need { slots[s]!.closing = true; return true }
        return false
    }

    mutating func land(inTray item: Int) {
        trayIncoming -= 1
        let kind = items[item].kind
        if let last = tray.lastIndex(where: { items[$0].kind == kind }) { tray.insert(item, at: last + 1) } else { tray.append(item) }
    }

    /// If a basket now wants this tray item (a new basket can arrive while it's flying to the tray), take it out and reserve the space.
    mutating func claim(_ item: Int) -> Int? {
        guard let k = tray.firstIndex(of: item) else { return nil }
        let kind = items[item].kind
        guard let s = slots.indices.first(where: { slots[$0]?.spec.kind == kind && slots[$0]?.closing == false && slots[$0]?.full == false }) else { return nil }
        tray.remove(at: k)
        slots[s]!.incoming += 1
        return s
    }

    /// Swaps a filled basket for the next one and returns the tray items that now fly into it.
    mutating func replace(_ s: Int) -> [Int] {
        slots[s] = queue.isEmpty || (s == 2 && thirdLocked) ? nil : Basket(spec: queue.removeFirst())
        guard let b = slots[s] else { return [] }
        let want = b.spec.need
        let moving = Array(tray.filter { items[$0].kind == b.spec.kind }.prefix(want))
        tray.removeAll { moving.contains($0) }
        slots[s]!.incoming += moving.count
        return moving
    }

    /// The tray is full and nothing in it can go anywhere.
    var stuck: Bool {
        guard tray.count >= trayCap, trayIncoming == 0 else { return false }
        if slots.contains(where: { $0?.closing == true || ($0?.incoming ?? 0) > 0 }) { return false }
        let wanted = Set(slots.compactMap { $0?.spec.kind })
        return !tray.contains { wanted.contains(items[$0].kind) }
    }
}


// MARK: - A simple player, for autoplay in screenshots

enum Solver {
    /// A sensible move: something a basket wants that you can reach; else whatever is lying on the most
    /// wanted things (preferring kinds that are coming up soon, or that the tray already holds).
    static func nextMove(_ b: Board) -> Int? {
        let free = b.items.indices.filter { b.present[$0] && b.free($0) }
        let wanted = Set(b.slots.compactMap { s in s.flatMap { $0.closing || $0.full ? nil : $0.spec.kind } })
        if let w = free.last(where: { wanted.contains(b.items[$0].kind) }) { return w }
        let order = b.queue.map(\.kind)
        let inTray = Dictionary(grouping: b.tray, by: { b.items[$0].kind }).mapValues(\.count)
        func cost(_ i: Int) -> Double {
            let k = b.items[i].kind
            // how many wanted things this one is lying on
            let frees = b.items.indices.filter { j in b.present[j] && wanted.contains(b.items[j].kind) && j < b.blockers.count && b.blockers[j].contains(i) }.count
            let soon = Double(order.firstIndex(of: k) ?? 30)
            return -Double(frees) * 10 - Double(inTray[k] ?? 0) * 3 + soon * 0.5
        }
        return free.min { cost($0) < cost($1) }
    }
}

// MARK: - What lies over what

enum Blockers {
    /// An item's picture frame on the room picture (picture points).
    @MainActor static func frame(_ it: PileItem, _ info: RoomArtInfo) -> CGRect {
        let art = ArtStore.shared.item(it.art), z = info.zoom * info.itemScale
        let ax = it.flip ? art.size.width - art.anchor.x : art.anchor.x
        return CGRect(x: it.pos.x - ax * z, y: it.pos.y - art.anchor.y * z, width: art.size.width * z, height: art.size.height * z)
    }

    /// For each item, the things in front of it that hide a good part of it (or that rest on it).
    /// You can only pick something up once nothing is lying over it.
    @MainActor static func compute(_ items: [PileItem], _ info: RoomArtInfo) -> [[Int]] {
        let frames = items.map { frame($0, info) }
        let z = info.zoom * info.itemScale
        let n = 18
        return items.indices.map { i in
            let fi = frames[i], ai = ArtStore.shared.item(items[i].art)
            var mine: [CGPoint] = []
            for gx in 0..<n { for gy in 0..<n {
                let p = CGPoint(x: fi.minX + fi.width * (CGFloat(gx) + 0.5) / CGFloat(n), y: fi.minY + fi.height * (CGFloat(gy) + 0.5) / CGFloat(n))
                if ai.solid(at: CGPoint(x: (p.x - fi.minX) / z, y: (p.y - fi.minY) / z), flip: items[i].flip, tilt: items[i].tilt) { mine.append(p) }
            } }
            var over: [Int] = []
            for j in items.indices where items[j].order > items[i].order {
                if items[j].under == i { over.append(j); continue }
                let fj = frames[j]
                guard fj.insetBy(dx: -fj.width * 0.2, dy: -fj.height * 0.2).intersects(fi), !mine.isEmpty else { continue }
                let aj = ArtStore.shared.item(items[j].art)
                let covered = mine.filter { p in aj.solid(at: CGPoint(x: (p.x - fj.minX) / z, y: (p.y - fj.minY) / z), flip: items[j].flip, tilt: items[j].tilt) }.count
                // any clear overlap counts (a sliver at the very edge aside): if you can see it lying on top, it blocks
                if covered >= max(3, Int(CGFloat(mine.count) * 0.06)) { over.append(j) }
            }
            return over
        }
    }
}

// MARK: - Playing levels through without the screen (to check they can be won)

enum LevelCheck {
    /// Plays a level with the Solver. Returns (won, items, moves, most things the tray held).
    @MainActor static func play(_ level: Level) -> (Bool, Int, Int, Int) {
        var b = Board(level)
        b.blockers = Blockers.compute(level.items, ArtStore.shared.room(level.room.art).1)
        var moves = 0, peak = 0
        func into(_ s: Int) {
            if b.land(inBasket: s) {
                for item in b.replace(s) { _ = item; into(s) }
            }
        }
        while moves < 3000 {
            if b.cleared { return (true, b.items.count, moves, peak) }
            guard let i = Solver.nextMove(b) else { break }
            moves += 1
            guard let d = b.route(b.items[i].kind) else { break }
            b.present[i] = false
            switch d {
            case .basket(let s): into(s)
            case .tray:
                b.land(inTray: i)
                if let s = b.claim(i) { into(s) }
            }
            peak = max(peak, b.tray.count)
            if b.stuck { break }
        }
        return (false, b.items.count, moves, peak)
    }

    /// Prints each level's layout in one line (for drawing previews off the phone):
    /// DUMP n room kind:need,... | art x y flip tilt ; ...
    @MainActor static func dump(_ from: Int, _ to: Int) {
        for n in from...to {
            let l = Level.make(n - 1)
            let b = l.baskets.map { "\($0.kind):\($0.need)" }.joined(separator: ",")
            let its = l.items.map { "\($0.art) \(Int($0.pos.x)) \(Int($0.pos.y)) \($0.flip ? 1 : 0) \(Int($0.tilt))" }.joined(separator: ";")
            print("DUMP \(n) \(l.room.art) \(l.hard ? 1 : 0) \(b)|\(its)")
        }
    }

    @MainActor static func run(_ from: Int, _ to: Int) {
        var lost: [Int] = []
        for n in from...to {
            let l = Level.make(n - 1)
            let (won, items, moves, peak) = play(l)
            let bl = Blockers.compute(l.items, ArtStore.shared.room(l.room.art).1)
            let buried = bl.filter { !$0.isEmpty }.count
            let first = Set(l.baskets.prefix(2).map(\.kind))
            let freeWanted = l.items.indices.filter { first.contains(l.items[$0].kind) && bl[$0].isEmpty }.count
            print("LEVEL \(n) items=\(items) won=\(won) moves=\(moves) peakTray=\(peak) buried=\(buried) freeWanted=\(freeWanted) baskets=\(l.baskets.map { "\($0.kind):\($0.need)" })")
            if !won { lost.append(n) }
        }
        print("LOST \(lost)")
    }
}

// MARK: - Seeded randomness (the same level every time)

struct SplitMix: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
