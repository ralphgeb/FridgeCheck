import Foundation
import CoreLocation

/// A tiny client for TfL's public Journey Planner (api.tfl.gov.uk). No key needed at low volume.
enum TfL {
    static let london = TimeZone(identifier: "Europe/London")!
    static var transitModes: String {
        "tube,dlr,overground,elizabeth-line,tram,national-rail,walking" + (Prefs.useBuses ? ",bus" : "")
    }

    enum TimeIs: String { case departing = "Departing", arriving = "Arriving" }

    enum Failure: LocalizedError {
        case noJourney, badResponse(Int), network(String)
        var errorDescription: String? {
            switch self {
            case .noJourney: return "No route found. Longway works in London for now."
            case .badResponse(let c): return "TfL's journey planner answered with an error (\(c)). Try again in a moment."
            case .network(let m): return m
            }
        }
    }

    static func journeys(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D,
                         at date: Date, timeIs: TimeIs, modes: String) async throws -> [Journey] {
        let f = DateFormatter()
        f.timeZone = london
        f.locale = Locale(identifier: "en_GB_POSIX")
        f.dateFormat = "yyyyMMdd"
        let day = f.string(from: date)
        f.dateFormat = "HHmm"
        let time = f.string(from: date)
        var c = URLComponents(string: "https://api.tfl.gov.uk/Journey/JourneyResults/\(fmt(from))/to/\(fmt(to))")!
        c.queryItems = [
            .init(name: "date", value: day), .init(name: "time", value: time),
            .init(name: "timeIs", value: timeIs.rawValue), .init(name: "mode", value: modes),
            .init(name: "walkingSpeed", value: Prefs.pace.tfl), .init(name: "journeyPreference", value: "LeastTime"),
            .init(name: "alternativeWalking", value: "false"),
        ]
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 20
        let data: Data, resp: URLResponse
        do { (data, resp) = try await URLSession.shared.data(for: req) }
        catch { throw Failure.network("Couldn't reach TfL. Check your connection.") }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if code == 404 { throw Failure.noJourney }
        guard code == 200 else { throw Failure.badResponse(code) }
        let decoded = try decoder.decode(Response.self, from: data)
        guard let js = decoded.journeys, !js.isEmpty else { throw Failure.noJourney }
        return js
    }

    private static func fmt(_ c: CLLocationCoordinate2D) -> String {
        String(format: "%.6f,%.6f", c.latitude, c.longitude)
    }

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        let f = DateFormatter()
        f.timeZone = london
        f.locale = Locale(identifier: "en_GB_POSIX")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        d.dateDecodingStrategy = .formatted(f)
        return d
    }()

    // MARK: Response shapes (only the parts Longway uses)

    struct Response: Decodable { let journeys: [Journey]? }

    struct Journey: Decodable {
        let startDateTime: Date
        let arrivalDateTime: Date
        let duration: Int
        let legs: [Leg]
    }

    struct Leg: Decodable {
        let duration: Int
        let departureTime: Date
        let arrivalTime: Date
        let distance: Double?
        let mode: Mode
        let instruction: Instruction?
        let routeOptions: [RouteOption]?
        let departurePoint: Point
        let arrivalPoint: Point
        let path: Path?

        var isWalking: Bool { mode.id == "walking" }
    }

    struct Mode: Decodable { let id: String }
    struct Instruction: Decodable { let summary: String? }
    struct RouteOption: Decodable {
        let name: String?
        let lineIdentifier: LineId?
        struct LineId: Decodable { let id: String? }
    }
    struct Point: Decodable {
        let commonName: String?
        let lat: Double?
        let lon: Double?
        var coordinate: CLLocationCoordinate2D? {
            guard let lat, let lon else { return nil }
            return .init(latitude: lat, longitude: lon)
        }
    }
    struct Path: Decodable {
        let lineString: String?
        let stopPoints: [Stop]?
        struct Stop: Decodable { let name: String? }

        var coordinates: [CLLocationCoordinate2D] {
            guard let s = lineString, let d = s.data(using: .utf8),
                  let pairs = try? JSONDecoder().decode([[Double]].self, from: d) else { return [] }
            return pairs.compactMap { $0.count >= 2 ? .init(latitude: $0[0], longitude: $0[1]) : nil }
        }
    }
}
