import SwiftUI

/// The player's progress, kept on the phone.
final class Progress: ObservableObject {
    static let shared = Progress()
    private let d = UserDefaults.standard

    @Published var level: Int { didSet { d.set(level, forKey: "level") } }            // next level to play (0-based)
    @Published var coins: Int { didSet { d.set(coins, forKey: "coins") } }
    @Published var undo: Int { didSet { d.set(undo, forKey: "b.undo") } }
    @Published var magnet: Int { didSet { d.set(magnet, forKey: "b.magnet") } }
    @Published var slot: Int { didSet { d.set(slot, forKey: "b.slot") } }
    @Published var stars: [Int: Int] { didSet { d.set(stars.map { "\($0.key):\($0.value)" }, forKey: "stars") } }
    @Published var lastGift: Date? { didSet { d.set(lastGift, forKey: "lastGift") } }
    @Published var streak: Int { didSet { d.set(streak, forKey: "streak") } }

    init() {
        level = d.integer(forKey: "level")
        coins = d.object(forKey: "coins") as? Int ?? 200
        undo = d.object(forKey: "b.undo") as? Int ?? 3
        magnet = d.object(forKey: "b.magnet") as? Int ?? 2
        slot = d.object(forKey: "b.slot") as? Int ?? 2
        var s: [Int: Int] = [:]
        for e in d.stringArray(forKey: "stars") ?? [] {
            let p = e.split(separator: ":"); if p.count == 2, let k = Int(p[0]), let v = Int(p[1]) { s[k] = v }
        }
        stars = s
        lastGift = d.object(forKey: "lastGift") as? Date
        streak = d.integer(forKey: "streak")
    }

    var giftReady: Bool {
        guard let g = lastGift else { return true }
        return !Calendar.current.isDateInToday(g)
    }

    /// Daily gift: more coins the longer your streak.
    func claimGift() -> Int {
        if let g = lastGift, Calendar.current.isDateInYesterday(g) { streak += 1 } else if !(lastGift.map { Calendar.current.isDateInToday($0) } ?? false) { streak = 1 }
        lastGift = Date()
        let amount = 50 + min(6, streak - 1) * 25
        coins += amount
        return amount
    }

    func finish(level i: Int, stars s: Int) -> Int {
        stars[i] = max(stars[i] ?? 0, s)
        let reward = 20 + s * 10 + (Level.isHard(i) ? 30 : 0)
        coins += reward
        if i == level { level += 1 }
        return reward
    }

    func reset() {
        level = 0; coins = 200; undo = 3; magnet = 2; slot = 2; stars = [:]; streak = 0; lastGift = nil
    }
}

extension Level {
    /// What a booster costs once the free ones are used up.
    static let boosterPrice = 200
    static func isHard(_ i: Int) -> Bool { i % Rooms.levelsPerRoom == 4 && i > 3 }
}
