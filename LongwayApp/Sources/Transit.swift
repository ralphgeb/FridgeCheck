import Foundation
import CoreLocation
import SwiftUI

/// Journeys anywhere with public transport, from Transitous (api.transitous.org): a free, open journey planner built on
/// the public timetables of most countries, with walking routes along real streets (OpenStreetMap).
enum Transit {
    static let base = "https://api.transitous.org/api/v1/plan"

    /// Which kinds of transport to use. Buses can be switched off in Settings.
    static var transitModes: String {
        Prefs.useBuses ? "TRANSIT" : "SUBWAY,TRAM,RAIL,REGIONAL_RAIL,REGIONAL_FAST_RAIL,HIGHSPEED_RAIL,LONG_DISTANCE,METRO,FERRY,FUNICULAR,AERIAL_LIFT"
    }

    enum Failure: LocalizedError {
        case noJourney, badResponse(Int), network
        var errorDescription: String? {
            switch self {
            case .noJourney: return "No route found between those places. Try somewhere with buses or trains nearby."
            case .badResponse(let c): return "The journey planner answered with an error (\(c)). Try again in a moment."
            case .network: return "Couldn't reach the journey planner. Check your connection."
            }
        }
    }

    /// Journeys using transport (each one has at least one ride). `arriveBy` plans backwards from `date`.
    static func journeys(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D, at date: Date, arriveBy: Bool) async throws -> [Journey] {
        let r = try await request(from: from, to: to, extra: [
            .init(name: "time", value: iso.string(from: date)),
            .init(name: "arriveBy", value: arriveBy ? "true" : "false"),
            .init(name: "transitModes", value: transitModes),
            .init(name: "numItineraries", value: "5"),
            .init(name: "language", value: Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? "en"),
            .init(name: "maxPreTransitTime", value: "1200"),
            .init(name: "maxPostTransitTime", value: "1200"),
        ])
        let js = (r.itineraries ?? []).map(Journey.init).filter { $0.legs.contains { !$0.isWalking } }
        guard !js.isEmpty else { throw Failure.noJourney }
        return js
    }

    /// The walking route between two points, along streets.
    static func walk(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) async -> Journey? {
        let r = try? await request(from: from, to: to, extra: [
            .init(name: "time", value: iso.string(from: Date())),
            .init(name: "directModes", value: "WALK"),
            .init(name: "transitModes", value: "WALK"),
            .init(name: "maxDirectTime", value: "21600"),
        ])
        return r?.direct?.first.map(Journey.init)
    }

    private static func request(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D, extra: [URLQueryItem]) async throws -> Response {
        var c = URLComponents(string: base)!
        c.queryItems = [.init(name: "fromPlace", value: fmt(from)), .init(name: "toPlace", value: fmt(to))] + extra
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 25
        req.setValue("Amble/\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1") (iOS walking planner)", forHTTPHeaderField: "User-Agent")
        // The free planner takes only a few requests at a time: wait for a free slot, and back off when it's busy.
        for attempt in 0..<5 {
            await Gate.shared.enter()
            let result: (Data, URLResponse)?
            do { result = try await URLSession.shared.data(for: req) } catch { result = nil }
            await Gate.shared.leave()
            guard let (data, resp) = result else { if attempt < 2 { continue } else { throw Failure.network } }
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if code == 429 || code == 503 {
                let wait = Double((resp as? HTTPURLResponse)?.value(forHTTPHeaderField: "Retry-After") ?? "") ?? (0.6 + Double(attempt) * 0.8)
                try? await Task.sleep(for: .seconds(min(wait, 4)))
                continue
            }
            guard code == 200 else { throw code == 404 ? Failure.noJourney : Failure.badResponse(code) }
            return try decoder.decode(Response.self, from: data)
        }
        throw Failure.badResponse(429)
    }

    /// At most two requests in flight at once.
    actor Gate {
        static let shared = Gate()
        private var busy = 0
        private var waiting: [CheckedContinuation<Void, Never>] = []
        func enter() async {
            if busy < 2 { busy += 1; return }
            await withCheckedContinuation { waiting.append($0) }
        }
        func leave() {
            if waiting.isEmpty { busy -= 1 } else { waiting.removeFirst().resume() }
        }
    }

    private static func fmt(_ c: CLLocationCoordinate2D) -> String { String(format: "%.6f,%.6f", c.latitude, c.longitude) }

    static let iso: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime]; return f }()
    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { dec in
            let s = try dec.singleValueContainer().decode(String.self)
            let f = ISO8601DateFormatter()
            f.formatOptions = s.contains(".") ? [.withInternetDateTime, .withFractionalSeconds] : [.withInternetDateTime]
            guard let date = f.date(from: s) else { throw DecodingError.dataCorrupted(.init(codingPath: dec.codingPath, debugDescription: s)) }
            return date
        }
        return d
    }()

    // MARK: The journey, as the app uses it

    struct Journey {
        var legs: [Leg]
        var start: Date { legs.first?.start ?? Date() }
        var end: Date { legs.last?.end ?? Date() }
        var duration: TimeInterval { end.timeIntervalSince(start) }

        init(_ it: Itinerary) { legs = it.legs.map(Leg.init) }
    }

    struct Leg {
        var mode: String            // WALK, BUS, SUBWAY, TRAM, RAIL…
        var name: String?           // "Northern", "4", "73"
        var longName: String?       // "Tokyo Metro Marunouchi Line"
        var color: Color?
        var fromName: String
        var toName: String
        var start: Date
        var end: Date
        var distance: Double?
        var coordinates: [CLLocationCoordinate2D]
        var stops: Int
        var isWalking: Bool { mode == "WALK" }

        init(_ l: Response.Leg) {
            mode = l.mode
            let long = l.routeLongName?.isEmpty == false ? l.routeLongName : nil
            var short = [l.displayName, l.routeShortName].compactMap { $0 }.first { !$0.isEmpty }
                .map { ($0.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? $0).replacingOccurrences(of: #"\s*\(.*\)$"#, with: "", options: .regularExpression) }
            // Some timetables only have an internal number ("17977954"): use the long name, or where it's heading.
            if let s = short, s.count >= 5, s.allSatisfy(\.isNumber) { short = nil }
            var named = long
            if short == nil, long == nil, let h = l.headsign, !h.isEmpty {
                named = (l.mode == "BUS" ? "Bus" : "Train") + " towards " + Transit.clean(h)
            }
            name = short ?? named
            longName = long ?? named
            color = l.routeColor.flatMap { UInt32($0, radix: 16) }.map { Color(hex: $0) }
            fromName = Transit.clean(l.from.name)
            toName = Transit.clean(l.to.name)
            start = l.startTime
            end = l.endTime
            distance = l.distance
            var pts = l.legGeometry.map { Polyline.decode($0.points, precision: $0.precision ?? 6) } ?? []
            if pts.isEmpty { pts = [l.from.coordinate, l.to.coordinate] }
            coordinates = pts
            stops = (l.intermediateStops?.count ?? 0) + 1
        }
    }

    /// "Clapham Common Underground Station" → "Clapham Common"; START/END → nothing.
    static func clean(_ s: String?) -> String {
        guard var s, !s.isEmpty, s != "START", s != "END" else { return "" }
        s = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s     // "都０１" → "都01"
        for suffix in [" Underground Station", " Rail Station", " DLR Station", " Station"] where s.hasSuffix(suffix) {
            s = String(s.dropLast(suffix.count))
        }
        // "S Anhalter Bahnhof (Berlin)" → "Anhalter Bahnhof"
        if let r = s.range(of: #"\s*\([^)]*\)$"#, options: .regularExpression) { s.removeSubrange(r) }
        for prefix in ["S+U ", "S ", "U "] where s.hasPrefix(prefix) && s.count > prefix.count + 3 { s = String(s.dropFirst(prefix.count)) }
        // "MADISON AV/E 35 ST" → "Madison Av/E 35 St"
        let letters = s.filter(\.isLetter)
        if letters.count > 3, letters == letters.uppercased() { s = s.capitalized }
        return s
    }

    // MARK: Response shapes (only the parts Amble uses)

    struct Response: Decodable {
        let itineraries: [Itinerary]?
        let direct: [Itinerary]?
        struct Leg: Decodable {
            let mode: String
            let from: Place
            let to: Place
            let startTime: Date
            let endTime: Date
            let distance: Double?
            let legGeometry: Geometry?
            let routeShortName: String?
            let routeLongName: String?
            let displayName: String?
            let headsign: String?
            let routeColor: String?
            let intermediateStops: [Place]?
        }
        struct Place: Decodable {
            let name: String?
            let lat: Double
            let lon: Double
            var coordinate: CLLocationCoordinate2D { .init(latitude: lat, longitude: lon) }
        }
        struct Geometry: Decodable { let points: String; let precision: Int? }
    }
    struct Itinerary: Decodable { let legs: [Response.Leg] }
}

/// Google's encoded polyline format, at any precision (Transitous uses 6 or 7 digits).
enum Polyline {
    static func decode(_ s: String, precision: Int) -> [CLLocationCoordinate2D] {
        let factor = pow(10.0, Double(precision))
        var out: [CLLocationCoordinate2D] = []
        var lat = 0, lon = 0
        var i = s.unicodeScalars.startIndex
        let scalars = s.unicodeScalars
        func next() -> Int? {
            var result = 0, shift = 0
            while i < scalars.endIndex {
                let b = Int(scalars[i].value) - 63
                i = scalars.index(after: i)
                result |= (b & 0x1F) << shift
                shift += 5
                if b < 0x20 { return (result & 1) != 0 ? ~(result >> 1) : (result >> 1) }
            }
            return nil
        }
        while i < scalars.endIndex {
            guard let dlat = next(), let dlon = next() else { break }
            lat += dlat; lon += dlon
            out.append(.init(latitude: Double(lat) / factor, longitude: Double(lon) / factor))
        }
        return out
    }
}
