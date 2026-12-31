import Foundation
import CoreGraphics

// MARK: - Rooms

struct Room: Identifiable {
    let id: Int
    let name: String
    let subtitle: String
    let art: String             // picture and spots: room_<art>.jpg / .json
    let cats: [String]          // the kinds of things that get left lying around in it
}

enum Rooms {
    static let all: [Room] = [
        Room(id: 0, name: "المجلس", subtitle: "كنب وطاولة ودلة قهوة", art: "living",
             cats: ["cushion", "blanket", "coffee", "fruit", "book", "electronics", "games", "clock", "mug", "candle", "plant", "snack", "glasses", "perfume", "toy"]),
        Room(id: 1, name: "غرفة الأخو", subtitle: "كورة وبلايستيشن وفوضى!", art: "brother",
             cats: ["clothes", "book", "cap", "ball", "games", "shoes", "snack", "clock", "mug", "glasses", "scarf", "perfume", "fruit", "blanket", "toy"]),
        Room(id: 2, name: "غرفة الأخت", subtitle: "روج ودباديب وشموع", art: "sister",
             cats: ["makeup", "hair", "toy", "bag", "candle", "scarf", "tees", "cushion", "perfume", "mug", "book", "shoes", "glasses", "plant"]),
    ]
    static let levelsPerRoom = 5
    static func room(forLevel index: Int) -> Room { all[(index / levelsPerRoom) % all.count] }
}

// MARK: - A level, generated from its number

struct BasketSpec: Equatable { let kind: String; let need: Int }

struct PileItem: Identifiable, Equatable {
    let id: Int
    let kind: String            // its category (what the baskets ask for)
    let art: String             // which drawing
    let pos: CGPoint            // where its base point sits on the room picture (picture points)
    let order: Int              // drawing order: higher is in front
    let flip: Bool              // drawn mirrored, so it lines up with the other wall
    let under: Int?             // the item it is resting on, if it's piled on something
}

struct Level {
    let index: Int
    let room: Room
    let hard: Bool
    let baskets: [BasketSpec]
    let items: [PileItem]
    let trayCap = 7

    /// The part of the room picture between the top bar and the tray (fractions of its height).
    static let bandTop: CGFloat = 0.15, bandBottom: CGFloat = 0.74

    /// Level `index` (0-based), always the same for the same number. A few layouts are tried until
    /// one that can be won without boosters turns up.
    @MainActor static func make(_ index: Int) -> Level {
        for salt in 0..<8 {
            let l = generate(index, salt: UInt64(salt))
            if LevelCheck.play(l).0 { return l }
        }
        return generate(index, salt: 0)
    }

    @MainActor static func generate(_ index: Int, salt: UInt64) -> Level {
        let room = Rooms.room(forLevel: index)
        let hard = Level.isHard(index)
        var rng = SplitMix(seed: UInt64(index) &* 0x9E3779B97F4A7C15 &+ 77 &+ salt &* 0xD1B54A32D192ED03)
        let store = ArtStore.shared
        let (_, info) = store.room(room.art)
        func rand() -> CGFloat { CGFloat(rng.next() % 10_000) / 10_000 }

        // how many boxes, of how many kinds: a few things to start, then piles and piles
        let nBoxes = index == 0 ? 3 : min(19, 4 + index * 2 / 3 + (hard ? 2 : 0))
        let nCats = min(room.cats.count, index == 0 ? 3 : min(3 + index / 4, 7))
        var cats = Array(room.cats.shuffled(using: &rng).prefix(nCats))
        // after the first level, always something soft and flat for the mess to pile up on
        let soft = Set(["blanket", "clothes", "tees", "book", "cushion", "scarf"])
        if index > 0, !cats.contains(where: soft.contains), let s = room.cats.first(where: soft.contains) { cats[cats.count - 1] = s }
        var perCat = Dictionary(uniqueKeysWithValues: cats.map { ($0, 1) })
        for _ in 0..<max(0, nBoxes - cats.count) { perCat[cats[Int(rng.next() % UInt64(cats.count))], default: 1] += 1 }
        var baskets: [BasketSpec] = []
        for c in cats {
            for _ in 0..<perCat[c]! {
                let need = index == 0 ? 4 : Int(rng.next() % 3) + 3
                baskets.append(BasketSpec(kind: c, need: need))
            }
        }
        baskets.shuffle(using: &rng)
        // two boxes for the same thing shouldn't be open side by side
        for i in 1..<max(1, baskets.count) {
            let near = baskets[max(0, i - 2)..<i].map(\.kind)
            if near.contains(baskets[i].kind), let j = baskets.indices.dropFirst(i + 1).first(where: { !near.contains(baskets[$0].kind) }) {
                baskets.swapAt(i, j)
            }
        }

        // every item, using each drawing in turn so no two neighbours look the same.
        // Things for the last boxes are laid down first (the bottom of the mess); things for the first boxes
        // go on top, so clearing them uncovers what the next boxes want.
        var artsLeft = Dictionary(uniqueKeysWithValues: cats.map { ($0, (store.variants[$0] ?? [$0]).shuffled(using: &rng)) })
        var keyed: [((String, String), CGFloat)] = []
        for (bi, b) in baskets.enumerated() {
            for _ in 0..<b.need {
                var list = artsLeft[b.kind]!
                if list.isEmpty { list = (store.variants[b.kind] ?? [b.kind]).shuffled(using: &rng) }
                let art = list.removeFirst()
                artsLeft[b.kind] = list
                keyed.append(((b.kind, art), CGFloat(bi) + CGFloat(rng.next() % 1000) / 1000 * 2.6))
            }
        }
        let wanted = keyed.sorted { $0.1 > $1.1 }.map(\.0)

        // ---- laying things out ----
        // Each spot is a strip (or a few rows) on a surface, lined up with one wall. Things go in a row
        // along it, side by side and touching a little. When the rows are full, more things get piled on the
        // soft flat ones (blankets, clothes, books...) and squeezed in front of others, so there are layers.
        let k = info.itemScale
        struct P3 { var x, y, z: CGFloat }
        struct Placed { let cat, art: String; let p: P3; let flip: Bool; let under: Int?; let level: Int; let root: CGFloat; let spot: Int }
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

        // rows: (spot, along-axis start, end, fixed coordinate)
        struct Row { let spot: Int; let a0, a1, fixed: CGFloat; var cursor: CGFloat }
        var rows: [Row] = []
        for (si, S) in info.surfaces.enumerated() {
            let n = max(1, S.rows)
            for j in 0..<n {
                if S.axis == "y" {
                    let x = S.x0 + (S.x1 - S.x0) * (CGFloat(n - 1 - j) + 0.5) / CGFloat(n)
                    rows.append(Row(spot: si, a0: S.y0, a1: S.y1, fixed: x, cursor: S.y0 + rand() * 6))
                } else {
                    let y = S.y0 + (S.y1 - S.y0) * (CGFloat(j) + 0.5) / CGFloat(n)
                    rows.append(Row(spot: si, a0: S.x0, a1: S.x1, fixed: y, cursor: S.x0 + rand() * 6))
                }
            }
        }
        func point(_ r: Row, along: CGFloat, jitter: CGFloat) -> P3 {
            let S = info.surfaces[r.spot]
            return S.axis == "y" ? P3(x: r.fixed + jitter, y: along, z: S.z) : P3(x: along, y: r.fixed + jitter, z: S.z)
        }
        func fits(_ S: Surface, _ art: ItemArt) -> Bool {
            if S.maxW > 0 && art.size.width * k > S.maxW { return false }
            if S.maxH > 0 && art.size.height * k > S.maxH { return false }
            if S.small && max(art.size.width, art.size.height) * k > 30 { return false }
            return true
        }

        var left: [(String, String)] = []
        // how many things each row holds side by side, and how much each row is wanted
        let avgL = wanted.map { length(store.item($0.1)) }.reduce(0, +) / CGFloat(max(1, wanted.count))
        // how deep each row is (across the strip): things are scattered over the whole of it, not along one line
        func depth(_ r: Row) -> CGFloat {
            let S = info.surfaces[r.spot]
            return (S.axis == "y" ? S.x1 - S.x0 : S.y1 - S.y0) / CGFloat(max(1, S.rows))
        }
        let cap = rows.map { r -> Int in
            let S = info.surfaces[r.spot]
            if S.maxW > 0 { return 1 }
            let along = max(1, Int((r.a1 - r.a0) / (avgL * (S.small ? 1.2 : 0.8))))
            return along * max(1, Int(depth(r) / (avgL * 0.75)))
        }
        let rowWeight = rows.map { r -> CGFloat in
            let S = info.surfaces[r.spot]
            let mid = picture(point(r, along: (r.a0 + r.a1) / 2, jitter: 0))
            // the middle of the room is what you see first, so it gets a little more
            let centre = 1 + 0.6 * max(0, 1 - abs(mid.x - info.w / 2) / (info.w / 2))
            let onScreen = index == 0 ? (abs(mid.x - info.w / 2) < info.w * 0.2 ? 1 : 0) : 1
            return S.w * centre * CGFloat(onScreen)
        }
        // the first layer: share the things out over every row, the emptiest (for its size and taste) first
        let firstCount = index == 0 ? wanted.count : Int(CGFloat(wanted.count) * (index < 4 ? 0.8 : 0.62))
        var assigned = Array(repeating: [(String, String)](), count: rows.count)
        for (n, w) in wanted.enumerated() {
            guard n < firstCount else { left.append(w); continue }
            let art = store.item(w.1)
            let open = rows.indices.filter { assigned[$0].count < cap[$0] && rowWeight[$0] > 0 && fits(info.surfaces[rows[$0].spot], art) }
            guard let r = open.min(by: { a, b in
                (CGFloat(assigned[a].count) + 0.5 + rand() * 0.3) / (CGFloat(cap[a]) * rowWeight[a]) <
                (CGFloat(assigned[b].count) + 0.5 + rand() * 0.3) / (CGFloat(cap[b]) * rowWeight[b])
            }) else { left.append(w); continue }
            assigned[r].append(w)
        }
        // then lay each row out evenly along its length
        for (r, list) in assigned.enumerated() where !list.isEmpty {
            let S = info.surfaces[rows[r].spot]
            let step = (rows[r].a1 - rows[r].a0) / CGFloat(list.count)
            let deep = max(0, depth(rows[r]) - 6)
            for (i, w) in list.enumerated() {
                let art = store.item(w.1)
                // spread along the strip, but loosely, and anywhere across its depth, like things dropped there
                let along = rows[r].a0 + step * (CGFloat(i) + 0.5) + (rand() - 0.5) * step * 0.7
                let p = point(rows[r], along: along, jitter: (rand() - 0.5) * deep)
                guard inBand(p, art) else { left.append(w); continue }
                let flip = S.small || S.maxW > 0 ? S.axis == "y" : rng.next() % 2 == 0
                placed.append(Placed(cat: w.0, art: w.1, p: p, flip: flip, under: nil, level: 0, root: p.x + p.y, spot: rows[r].spot))
            }
        }
        // later layers: pile things on the soft flat things, or squeeze them in just in front of others
        var guardCount = 0
        left.reverse()      // the things for the first boxes come out last, so they end up on top
        while !left.isEmpty && guardCount < 4000 {
            guardCount += 1
            let w = left.removeLast()
            let art = store.item(w.1)
            let bases = placed.indices.filter { b in
                let a = store.item(placed[b].art)
                // only on something flat and bigger than itself (a game box can go on a blanket, never a blanket on a game box)
                return a.thickness > 0 && a.size.width >= art.size.width * 1.1 && (stackTop[b] ?? 0) == 0 && placed[b].level < 2 && !info.surfaces[placed[b].spot].small && info.surfaces[placed[b].spot].maxW == 0
            }
            if !bases.isEmpty && rand() < 0.75 {
                let b = bases[Int(rng.next() % UInt64(bases.count))]
                let base = placed[b], ba = store.item(base.art)
                let S = info.surfaces[base.spot]
                let shift = (rand() - 0.5) * length(ba) * 0.4
                var p = base.p
                if S.axis == "y" { p.y += shift } else { p.x += shift }
                p.z += ba.thickness * k
                if inBand(p, art) {
                    stackTop[b] = 1
                    placed.append(Placed(cat: w.0, art: w.1, p: p, flip: rng.next() % 2 == 0, under: b, level: base.level + 1, root: base.root, spot: base.spot))
                    continue
                }
            }
            // in front of something already there, on the same surface
            let fronts = placed.indices.filter { !info.surfaces[placed[$0].spot].small && info.surfaces[placed[$0].spot].maxW == 0 && placed[$0].under == nil }
            guard !fronts.isEmpty else { break }
            let f = fronts[Int(rng.next() % UInt64(fronts.count))]
            let S = info.surfaces[placed[f].spot]
            var p = placed[f].p
            let toward = 6 + rand() * 8
            let along = (rand() - 0.5) * length(art)
            if S.axis == "y" { p.x = min(S.x1 + 4, p.x + toward); p.y = min(S.y1, max(S.y0, p.y + along)) }
            else { p.y = min(S.y1 + 4, p.y + toward); p.x = min(S.x1, max(S.x0, p.x + along)) }
            if inBand(p, art) {
                placed.append(Placed(cat: w.0, art: w.1, p: p, flip: rng.next() % 2 == 0, under: nil, level: 0, root: p.x + p.y, spot: placed[f].spot))
            } else if guardCount < 3000 {
                left.insert(w, at: 0)
            }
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
                            under: e.under.flatMap { newIndex[$0] })
        }
        // only boxes for what made it into the room (a crowded room can leave a few things out)
        var have = Dictionary(grouping: items, by: \.kind).mapValues(\.count)
        var kept: [BasketSpec] = []
        for b in baskets {
            let n = have[b.kind] ?? 0
            if n >= b.need { kept.append(b); have[b.kind] = n - b.need }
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
            PileItem(id: n, kind: it.kind, art: it.art, pos: it.pos, order: n, flip: it.flip, under: it.under.flatMap { remap[$0] })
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

    /// Nothing is lying on top of it.
    func free(_ i: Int) -> Bool { i >= blockers.count || blockers[i].allSatisfy { !present[$0] } }

    init(_ level: Level) {
        items = level.items
        present = Array(repeating: true, count: level.items.count)
        let first = level.baskets.prefix(3).map { Basket(spec: $0) }
        slots = first + Array(repeating: nil, count: 3 - first.count)
        queue = Array(level.baskets.dropFirst(3))
        trayCap = level.trayCap
    }

    var cleared: Bool { slots.allSatisfy { $0 == nil } && queue.isEmpty }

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
        slots[s] = queue.isEmpty ? nil : Basket(spec: queue.removeFirst())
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
        let n = 12
        return items.indices.map { i in
            let fi = frames[i], ai = ArtStore.shared.item(items[i].art)
            var mine: [CGPoint] = []
            for gx in 0..<n { for gy in 0..<n {
                let p = CGPoint(x: fi.minX + fi.width * (CGFloat(gx) + 0.5) / CGFloat(n), y: fi.minY + fi.height * (CGFloat(gy) + 0.5) / CGFloat(n))
                if ai.solid(at: CGPoint(x: (p.x - fi.minX) / z, y: (p.y - fi.minY) / z), flip: items[i].flip) { mine.append(p) }
            } }
            var over: [Int] = []
            for j in items.indices where items[j].order > items[i].order {
                if items[j].under == i { over.append(j); continue }
                let fj = frames[j]
                guard fj.intersects(fi), !mine.isEmpty else { continue }
                let aj = ArtStore.shared.item(items[j].art)
                let covered = mine.filter { p in fj.contains(p) && aj.solid(at: CGPoint(x: (p.x - fj.minX) / z, y: (p.y - fj.minY) / z), flip: items[j].flip) }.count
                if CGFloat(covered) / CGFloat(mine.count) > 0.2 { over.append(j) }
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

    @MainActor static func run(_ from: Int, _ to: Int) {
        var lost: [Int] = []
        for n in from...to {
            let (won, items, moves, peak) = play(Level.make(n - 1))
            print("LEVEL \(n) items=\(items) won=\(won) moves=\(moves) peakTray=\(peak)")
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
