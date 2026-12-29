import Foundation
import SwiftUI

/// The walker's preferences (Settings tab).
enum Prefs {
    enum Pace: String, CaseIterable, Identifiable {
        case slow, average, fast
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
        var tfl: String { rawValue.capitalized }                       // TfL's walkingSpeed values
        var metersPerSecond: Double { self == .slow ? 1.1 : self == .fast ? 1.55 : 1.3 }
        var note: String { self == .slow ? "An easy stroll" : self == .fast ? "A brisk walk" : "A normal city pace" }
    }
    static let paceKey = "pace", spareKey = "spareMinutes", busKey = "useBuses"
    static let goalKey = "stepGoal", milesKey = "useMiles", introKey = "seenIntro"
    static var stepGoal: Int { UserDefaults.standard.object(forKey: goalKey) as? Int ?? 10_000 }
    static var miles: Bool { UserDefaults.standard.bool(forKey: milesKey) }

    /// Saved places (Home, Work), set in Settings, one tap from the planner.
    static func saved(_ key: String) -> Place? {
        guard let d = UserDefaults.standard.dictionary(forKey: "place." + key),
              let name = d["name"] as? String, let lat = d["lat"] as? Double, let lon = d["lon"] as? Double else { return nil }
        return Place(name: name, coordinate: .init(latitude: lat, longitude: lon))
    }
    static func save(_ p: Place?, as key: String) {
        if let p { UserDefaults.standard.set(["name": p.name, "lat": p.coordinate.latitude, "lon": p.coordinate.longitude], forKey: "place." + key) }
        else { UserDefaults.standard.removeObject(forKey: "place." + key) }
    }
    static var pace: Pace { Pace(rawValue: UserDefaults.standard.string(forKey: paceKey) ?? "") ?? .average }
    static var spareMinutes: Int { UserDefaults.standard.object(forKey: spareKey) as? Int ?? 3 }
    static var useBuses: Bool { UserDefaults.standard.object(forKey: busKey) as? Bool ?? true }
}

/// A walk you started, kept on the phone for the Walks tab.
struct WalkRecord: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var from: String
    var to: String
    var walkMinutes: Int
    var meters: Double
    var extraMinutes: Int          // walking added compared with the fastest route
    var extraMeters: Double? = nil // distance added compared with the fastest route ("bonus distance")
    var bonusMeters: Double { extraMeters ?? Double(extraMinutes) * 78 }   // older records: estimate from minutes
}

@MainActor
final class WalkLog: ObservableObject {
    static let shared = WalkLog()
    @Published private(set) var walks: [WalkRecord] = []
    private let key = "walks.v1"

    init() {
        if let d = UserDefaults.standard.data(forKey: key), let w = try? JSONDecoder().decode([WalkRecord].self, from: d) { walks = w }
    }

    func add(_ w: WalkRecord) {
        walks.insert(w, at: 0)
        save()
    }

    func replaceAll(_ w: [WalkRecord]) { walks = w }        // demo screenshots only (not saved)
    func clear() { walks = []; save() }

    private func save() {
        if let d = try? JSONEncoder().encode(walks) { UserDefaults.standard.set(d, forKey: key) }
    }

    /// Everything the long ways have added, ever.
    var bonusMeters: Double { walks.reduce(0) { $0 + $1.bonusMeters } }
    var totalMeters: Double { walks.reduce(0) { $0 + $1.meters } }
    var stepsToday: Int { Health.steps(walks.filter { Calendar.current.isDateInToday($0.date) }.reduce(0) { $0 + $1.meters }) }
    /// Days in a row (up to today or yesterday) with at least one long walk.
    var streak: Int {
        let cal = Calendar.current
        let days = Set(walks.map { cal.startOfDay(for: $0.date) })
        var d = cal.startOfDay(for: Date())
        if !days.contains(d) { d = cal.date(byAdding: .day, value: -1, to: d)! }
        var n = 0
        while days.contains(d) { n += 1; d = cal.date(byAdding: .day, value: -1, to: d)! }
        return n
    }

    var thisWeek: [WalkRecord] {
        let start = Calendar.current.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        return walks.filter { $0.date >= start }
    }
}
