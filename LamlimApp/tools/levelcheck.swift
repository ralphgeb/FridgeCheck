import Foundation

// Checks the level generator: every level solvable, how big, how long it takes.
// swiftc -O -parse-as-library -o /tmp/lvl Sources/Levels.swift tools/levelcheck.swift && /tmp/lvl
@main struct LevelCheck {
    static func main() {
        let n = Int(CommandLine.arguments.dropFirst().first ?? "60") ?? 60
        var worst = 0.0
        for i in 0..<n {
            let t = Date()
            let lv = Level.make(i)
            let dt = Date().timeIntervalSince(t)
            worst = max(worst, dt)
            var tight = 0
            for cap in stride(from: 7, through: 2, by: -1) where Solver.solve(lv, trayCap: cap) { tight = cap }
            print(String(format: "%3d %@ %@ baskets %2d items %3d size %3.0f  minTray %d  %.2fs", i + 1, lv.room.name, lv.hard ? "HARD" : "    ",
                         lv.baskets.count, lv.items.count, lv.items.first?.size ?? 0, tight, dt))
        }
        print(String(format: "slowest %.2fs", worst))
    }
}
