import Foundation
import CoreGraphics

// MARK: - Rooms

struct Room: Identifiable {
    let id: Int
    let name: String
    let subtitle: String
    let style: RoomStyle
    let items: [String]
}

enum RoomStyle { case brother, sister, eid, kitchen, kashta, garage, beach, majlis, study, souq }

enum Rooms {
    static let all: [Room] = [
        Room(id: 0, name: "غرفة الأخو", subtitle: "كورة وبلايستيشن وفوضى!", style: .brother,
             items: ["ball", "pad", "headset", "sneaker", "cap", "trophy", "phone", "popcorn", "soda", "racecar", "joystick", "posterBall", "posterDrift", "baloot", "shemagh"]),
        Room(id: 1, name: "غرفة الأخت", subtitle: "روج وفيونكات ودباديب", style: .sister,
             items: ["lipstick", "bow", "teddy", "handbag", "dress", "ring", "unicorn", "heart", "mirror", "flower", "crown", "posterSinger", "posterGamer", "oud", "nail"]),
        Room(id: 2, name: "ليلة العيد", subtitle: "عيديات وحلاو في كل مكان", style: .eid,
             items: ["moon", "star", "gift", "candy", "lolly", "balloon", "eidiya", "choco", "donut", "fireworks", "fanous", "maamoul", "teddy"]),
        Room(id: 3, name: "المطبخ", subtitle: "قبل لا تجي أمي!", style: .kitchen,
             items: ["falafel", "shawarma", "bread", "lemon", "garlic", "chili", "tomato", "cucumber", "honey", "milk", "rice", "chicken", "pan", "watermelon", "spices", "dates"]),
        Room(id: 4, name: "الكشتة", subtitle: "خيمة ونار وسوالف", style: .kashta,
             items: ["tent", "wood", "camel", "compass", "torch", "kite", "telescope", "meat", "juice", "falcon", "cactus", "dallah", "finjan", "dates"]),
        Room(id: 5, name: "كراج الدرفت", subtitle: "كفرات وزيت وسيارات", style: .garage,
             items: ["racecar", "car", "tyre", "wrench", "bolt", "oil", "flag", "fuel", "glove", "helmet", "bike", "battery", "posterDrift", "soda"]),
        Room(id: 6, name: "الكورنيش", subtitle: "بحر وآيس كريم", style: .beach,
             items: ["shell", "sandal", "shades", "bucket", "crab", "fish", "icecream", "volley", "buoy", "coconut", "umbrella", "juice", "kite"]),
        Room(id: 7, name: "المجلس", subtitle: "الضيوف جايين!", style: .majlis,
             items: ["dallah", "finjan", "dates", "mabkhara", "maamoul", "istikana", "cushion", "teapot", "candle", "fanous", "baloot", "oud"]),
        Room(id: 8, name: "غرفة المذاكرة", subtitle: "بكرة اختبار!", style: .study,
             items: ["pencil", "setsquare", "ruler", "notebook", "crayon", "schoolbag", "laptop", "abacus", "clip", "scissors", "globe", "headset", "juice"]),
        Room(id: 9, name: "السوق القديم", subtitle: "بهارات وذهب وتحف", style: .souq,
             items: ["basket", "scarf", "gem", "coin", "jar", "lamp", "olive", "grapes", "thread", "key", "spices", "pomegranate", "dates", "oud", "shemagh"]),
    ]
    static let levelsPerRoom = 5
    static func room(forLevel index: Int) -> Room { all[(index / levelsPerRoom) % all.count] }
}

// MARK: - A level, generated from its number

struct BasketSpec: Equatable { let kind: String; let need: Int }

struct PileItem: Identifiable, Equatable {
    let id: Int
    let kind: String
    var center: CGPoint          // in the reference pile space (Level.size)
    let size: CGFloat
    let rotation: Double
    var z: Int
    var radius: CGFloat { size * 0.40 }
}

struct Level {
    static let size = CGSize(width: 390, height: 540)
    let index: Int
    let room: Room
    let hard: Bool
    let baskets: [BasketSpec]
    let items: [PileItem]
    let trayCap = 7

    /// Builds level `index` (0-based). Always the same for the same number, and always solvable:
    /// a greedy player with a smaller tray than yours must be able to clear it.
    static func make(_ index: Int) -> Level {
        let room = Rooms.room(forLevel: index)
        let hard = index % Rooms.levelsPerRoom == 4 && index > 3
        let tier = Double(index / (Rooms.levelsPerRoom * Rooms.all.count))
        let d = min(1, Double(index) * 0.03 + tier * 0.25 + (hard ? 0.12 : 0))
        let margin = index < 3 ? 3 : index < 10 ? 2 : 1
        for attempt in 0..<30 {
            var rng = SplitMix(seed: UInt64(index) &* 7919 &+ UInt64(attempt) &* 104_729 &+ 17)
            let lv = build(index: index, room: room, hard: hard, d: d, rng: &rng)
            if Solver.solve(lv, trayCap: lv.trayCap - (hard ? 0 : margin)) { return lv }
        }
        var rng = SplitMix(seed: UInt64(index))
        return build(index: index, room: room, hard: false, d: 0, rng: &rng)
    }

    private static func build(index: Int, room: Room, hard: Bool, d: Double, rng: inout SplitMix) -> Level {
        let kinds = room.items.shuffled(using: &rng)
        // Level 1 is a gentle 3×3; then more baskets and bigger orders, up to ~20 baskets and 90+ things.
        let basketCount = index == 0 ? 3 : min(16, 4 + Int((d * 12).rounded()) + (hard ? 2 : 0))
        let minCopies = index < 2 ? 3 : 3 + Int((d * 1.5).rounded())
        let maxCopies = index < 2 ? 3 : 3 + Int((d * 3).rounded())
        var specs: [BasketSpec] = []
        for i in 0..<basketCount {
            // past the room's own items, baskets ask again for things already collected
            specs.append(BasketSpec(kind: kinds[i % kinds.count], need: Int.random(in: minCopies...max(minCopies, maxCopies), using: &rng)))
        }
        // Items for later baskets tend to sit on top, so you have to dig (and park things in the tray).
        let inWay = 0.12 + 0.75 * d
        var pieces: [(kind: String, order: Double)] = []
        for (q, s) in specs.enumerated() {
            for _ in 0..<s.need {
                let later = Double(q) / Double(max(1, specs.count - 1))
                pieces.append((s.kind, inWay * later + (1 - inWay) * Double.random(in: 0...1, using: &rng)))
            }
        }
        let n = pieces.count
        let area = Level.size.width * Level.size.height
        // How many layers deep the pile is: a thin scatter at first, a proper heap later.
        let layers = 1.3 + 1.6 * CGFloat(d)
        let size = min(118, max(60, (area * layers / CGFloat(n)).squareRoot()))
        // spread over a jittered grid so there are no big empty holes
        let cols = max(3, Int((CGFloat(n) * Level.size.width / Level.size.height).squareRoot().rounded(.up)))
        let rows = Int((Double(n) / Double(cols)).rounded(.up))
        var cells = Array(0..<(cols * rows)).shuffled(using: &rng)
        let inset = size * 0.42
        let cw = (Level.size.width - inset * 2) / CGFloat(max(1, cols - 1))
        let ch = (Level.size.height - inset * 2) / CGFloat(max(1, rows - 1))
        let sorted = pieces.enumerated().sorted { $0.element.order < $1.element.order }
        var items: [PileItem] = []
        for (z, entry) in sorted.enumerated() {
            let cell = cells.removeLast()
            let cx = inset + CGFloat(cell % cols) * cw + CGFloat.random(in: -0.45...0.45, using: &rng) * cw
            let cy = inset + CGFloat(cell / cols) * ch + CGFloat.random(in: -0.45...0.45, using: &rng) * ch
            items.append(PileItem(id: entry.offset, kind: entry.element.kind,
                                  center: CGPoint(x: min(max(cx, inset), Level.size.width - inset), y: min(max(cy, inset), Level.size.height - inset)),
                                  size: size * CGFloat.random(in: 0.88...1.12, using: &rng),
                                  rotation: Double.random(in: -24...24, using: &rng), z: z))
            if cells.isEmpty { cells = Array(0..<(cols * rows)).shuffled(using: &rng) }
        }
        return Level(index: index, room: room, hard: hard, baskets: specs, items: items)
    }
}

// MARK: - The rules, shared by the game and the solver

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

    /// The item on top at a point, if any.
    func hit(_ pt: CGPoint) -> Int? {
        var best: Int?
        for (i, it) in items.enumerated() where present[i] {
            let dx = it.center.x - pt.x, dy = it.center.y - pt.y
            if dx * dx + dy * dy <= it.radius * it.radius * 1.05 {
                if best == nil || it.z > items[best!].z { best = i }
            }
        }
        return best
    }

    /// Can you tap this item, or is it completely buried under others?
    func free(_ i: Int) -> Bool {
        let it = items[i]
        var probes = [it.center]
        for k in 0..<8 {
            let a = Double(k) / 8 * 2 * .pi
            probes.append(CGPoint(x: it.center.x + cos(a) * it.radius * 0.62, y: it.center.y + sin(a) * it.radius * 0.62))
        }
        return probes.contains { p in
            !items.indices.contains { j in
                guard present[j], items[j].z > it.z else { return false }
                let dx = items[j].center.x - p.x, dy = items[j].center.y - p.y
                return dx * dx + dy * dy < items[j].radius * items[j].radius * 0.9
            }
        }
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

// MARK: - A simple player, used to make sure every level can be cleared

enum Solver {
    /// The smallest tray a greedy player needs to clear the level (nil if even 7 isn't enough).
    static func minTray(_ level: Level) -> Int? {
        guard solve(level, trayCap: level.trayCap) else { return nil }
        var cap = level.trayCap
        while cap > 1, solve(level, trayCap: cap - 1) { cap -= 1 }
        return cap
    }

    static func solve(_ level: Level, trayCap: Int) -> Bool {
        var b = Board(level)
        b.trayCap = trayCap
        var guardSteps = 0
        while !b.cleared {
            guardSteps += 1
            if guardSteps > 2000 { return false }
            let free = b.items.indices.filter { b.present[$0] && b.free($0) }
            if free.isEmpty { return false }
            let wanted = Set(b.slots.compactMap { $0?.spec.kind })
            let order = b.queue.map(\.kind)
            let pick = free.first { wanted.contains(b.items[$0].kind) }
                ?? free.min { (order.firstIndex(of: b.items[$0].kind) ?? 99, -b.items[$0].z) < (order.firstIndex(of: b.items[$1].kind) ?? 99, -b.items[$1].z) }!
            b.present[pick] = false
            guard let dest = b.route(b.items[pick].kind) else { return false }
            switch dest {
            case .basket(let s): settle(&b, s)
            case .tray:
                b.land(inTray: pick)
                if b.stuck { return false }
            }
        }
        return true
    }

    private static func settle(_ b: inout Board, _ s: Int) {
        if b.land(inBasket: s) {
            let moving = b.replace(s)
            for _ in moving { settle(&b, s) }
        }
    }

    /// Every move a perfect greedy player would make, for the screenshot autoplay.
    static func nextMove(_ b: Board) -> Int? {
        let free = b.items.indices.filter { b.present[$0] && b.free($0) }
        let wanted = Set(b.slots.compactMap { s in s.flatMap { $0.closing || $0.full ? nil : $0.spec.kind } })
        let order = b.queue.map(\.kind)
        return free.first { wanted.contains(b.items[$0].kind) }
            ?? free.min { (order.firstIndex(of: b.items[$0].kind) ?? 99, -b.items[$0].z) < (order.firstIndex(of: b.items[$1].kind) ?? 99, -b.items[$1].z) }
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
