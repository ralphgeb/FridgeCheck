import Foundation
import CoreGraphics

// MARK: - Rooms

struct Room: Identifiable {
    let id: Int
    let name: String
    let subtitle: String
    let art: String             // picture and surfaces: room_<art>.jpg / .json
    let cats: [String]          // the kinds of things that get left lying around in it
}

enum Rooms {
    static let all: [Room] = [
        Room(id: 0, name: "غرفة الأخو", subtitle: "كورة وبلايستيشن وفوضى!", art: "brother",
             cats: ["clock", "mug", "phone", "glasses", "ball", "controller", "perfume", "cap", "shirt", "shemagh", "sneaker", "book", "snack"]),
        Room(id: 1, name: "غرفة الأخت", subtitle: "روج ودباديب وشموع", art: "sister",
             cats: ["lipstick", "nail", "teddy", "bag", "candle", "hair", "sheila", "perfume", "mug", "phone", "book", "glasses"]),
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
}

struct Level {
    let index: Int
    let room: Room
    let hard: Bool
    let baskets: [BasketSpec]
    let items: [PileItem]
    let trayCap = 7

    /// Level `index` (0-based), always the same for the same number.
    @MainActor static func make(_ index: Int) -> Level {
        let room = Rooms.room(forLevel: index)
        let hard = Level.isHard(index)
        var rng = SplitMix(seed: UInt64(index) &* 0x9E3779B97F4A7C15 &+ 77)
        let store = ArtStore.shared
        let (_, info) = store.room(room.art)

        // which kinds of things, and how many baskets of each
        let nCats = min(room.cats.count, index == 0 ? 3 : 4 + min(index / 3, 3) + (hard ? 1 : 0))
        let cats = Array(room.cats.shuffled(using: &rng).prefix(nCats))
        var baskets: [BasketSpec] = []
        for c in cats {
            let boxes = index < 3 ? 1 : (rng.next() % 3 == 0 ? 2 : 1)
            for _ in 0..<boxes {
                let need = index == 0 ? 4 : Int(rng.next() % 3) + 3 + (index > 6 && rng.next() % 2 == 0 ? 1 : 0)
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

        // every item, using each drawing in turn so no two neighbours look the same
        var wanted: [(String, String)] = []
        for c in cats {
            let count = baskets.filter { $0.kind == c }.reduce(0) { $0 + $1.need }
            let arts = (store.variants[c] ?? [c]).shuffled(using: &rng)
            for k in 0..<count { wanted.append((c, arts[k % arts.count])) }
        }
        wanted.shuffle(using: &rng)

        // scatter them over the room's surfaces, spread out but allowed to overlap a little
        struct Placed { let x, y, z: CGFloat; let surface: Int }
        var placed: [Placed] = []
        let surf = info.surfaces
        // only the part of each surface you can see between the boxes at the top and the buttons at the bottom counts
        func visible(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> Bool {
            let py = info.picture(x: x, y: y, z: z).y
            return py > info.h * 0.37 && py < info.h * 0.74
        }
        let seen: [CGFloat] = surf.map { S in
            var n = 0
            for i in 0..<8 { for j in 0..<8 {
                if visible(S.x0 + (S.x1 - S.x0) * (CGFloat(i) + 0.5) / 8, S.y0 + (S.y1 - S.y0) * (CGFloat(j) + 0.5) / 8, S.z) { n += 1 }
            } }
            return CGFloat(n) / 64
        }
        let weights = surf.indices.map { (surf[$0].x1 - surf[$0].x0) * (surf[$0].y1 - surf[$0].y0) * surf[$0].w * seen[$0] }
        let total = max(1, weights.reduce(0, +))
        // roughly how many things fit on each surface without hiding each other
        let capacity = surf.indices.map { Int((surf[$0].x1 - surf[$0].x0) * (surf[$0].y1 - surf[$0].y0) * seen[$0] / 800) }
        var used = Array(repeating: 0, count: surf.count)
        var result: [(String, String, Placed)] = []
        for (cat, art) in wanted {
            // pick a surface by size and taste, skipping ones that are already full
            let open = surf.indices.map { k in used[k] < capacity[k] ? weights[k] : 0 }
            let openTotal = open.reduce(0, +)
            let w = openTotal > 0 ? open : weights
            var r = CGFloat(rng.next() % 10_000) / 10_000 * (openTotal > 0 ? openTotal : total)
            var s = 0
            while s < surf.count - 1 && (r > w[s] || w[s] == 0) { r -= w[s]; s += 1 }
            used[s] += 1
            let S = surf[s]
            var best: Placed?
            var bestGap: CGFloat = -1
            for _ in 0..<40 {
                let x = S.x0 + CGFloat(rng.next() % 1000) / 1000 * (S.x1 - S.x0)
                let y = S.y0 + CGFloat(rng.next() % 1000) / 1000 * (S.y1 - S.y0)
                if !visible(x, y, S.z) { continue }
                let gap = placed.map { hypot($0.x - x, $0.y - y) + abs($0.z - S.z) }.min() ?? 999
                if gap > bestGap { bestGap = gap; best = Placed(x: x, y: y, z: S.z, surface: s) }
                if gap > 34 { break }
            }
            let spot = best ?? Placed(x: (S.x0 + S.x1) / 2, y: (S.y0 + S.y1) / 2, z: S.z, surface: s)
            placed.append(spot)
            result.append((cat, art, spot))
        }
        // things nearer the viewer are drawn later
        let sorted = result.sorted { ($0.2.x + $0.2.y, $0.2.z) < ($1.2.x + $1.2.y, $1.2.z) }
        let items = sorted.enumerated().map { k, e in
            PileItem(id: k, kind: e.0, art: e.1, pos: info.picture(x: e.2.x, y: e.2.y, z: e.2.z), order: k)
        }
        return Level(index: index, room: room, hard: hard, baskets: baskets, items: items)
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
    static func nextMove(_ b: Board) -> Int? {
        let free = b.items.indices.filter { b.present[$0] }
        let wanted = Set(b.slots.compactMap { s in s.flatMap { $0.closing || $0.full ? nil : $0.spec.kind } })
        let order = b.queue.map(\.kind)
        return free.last { wanted.contains(b.items[$0].kind) }
            ?? free.min { (order.firstIndex(of: b.items[$0].kind) ?? 99) < (order.firstIndex(of: b.items[$1].kind) ?? 99) }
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
