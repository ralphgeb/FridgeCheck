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

    private func save() {
        if let d = try? JSONEncoder().encode(walks) { UserDefaults.standard.set(d, forKey: key) }
    }

    var thisWeek: [WalkRecord] {
        let start = Calendar.current.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        return walks.filter { $0.date >= start }
    }
}
