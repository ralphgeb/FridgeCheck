import SwiftUI
import CoreLocation
import MapKit   // only for address search suggestions; the map itself is Google's

enum Theme {
    static let bg = Color(red: 0.965, green: 0.953, blue: 0.925)
    static let card = Color.white
    static let ink = Color(red: 0.11, green: 0.16, blue: 0.14)
    static let muted = Color(red: 0.42, green: 0.46, blue: 0.44)
    static let line = Color(red: 0.90, green: 0.88, blue: 0.84)
    static let walk = Color(red: 0.12, green: 0.62, blue: 0.42)
    static let walkSoft = Color(red: 0.89, green: 0.96, blue: 0.93)
    static let accent = Color(red: 1.0, green: 0.42, blue: 0.24)

    /// TfL's official line colours.
    static func lineColor(lineId: String, mode: String) -> Color {
        let hex: UInt32
        switch lineId {
        case "bakerloo": hex = 0xB36305
        case "central": hex = 0xE32017
        case "circle": hex = 0xFFD300
        case "district": hex = 0x00782A
        case "hammersmith-city": hex = 0xF3A9BB
        case "jubilee": hex = 0xA0A5A9
        case "metropolitan": hex = 0x9B0056
        case "northern": hex = 0x000000
        case "piccadilly": hex = 0x003688
        case "victoria": hex = 0x0098D4
        case "waterloo-city": hex = 0x95CDBA
        case "elizabeth": hex = 0x6950A1
        case "dlr": hex = 0x00A4A7
        default:
            switch mode {
            case "bus": hex = 0xDC241F
            case "overground": hex = 0xEE7C0E
            case "elizabeth-line": hex = 0x6950A1
            case "dlr": hex = 0x00A4A7
            case "tram": hex = 0x84B817
            case "national-rail": hex = 0x5A6470
            default: hex = 0x5A6470
            }
        }
        return Color(hex: hex)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Date {
    var hm: String {
        let f = DateFormatter()
        f.timeZone = TfL.london
        f.dateFormat = "HH:mm"
        return f.string(from: self)
    }
}

func minutesText(_ m: Int) -> String {
    m < 60 ? "\(m) min" : (m % 60 == 0 ? "\(m / 60) h" : "\(m / 60) h \(m % 60)")
}

// MARK: - Location

@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var location: CLLocation?
    @Published var authorized = false
    private let manager = CLLocationManager()
    private var once: [(CLLocation?) -> Void] = []

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.activityType = .fitness
    }

    func current() async -> CLLocation? {
        if let l = location, Date().timeIntervalSince(l.timestamp) < 60 { return l }
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
        return await withCheckedContinuation { c in once.append { c.resume(returning: $0) } }
    }

    func startTracking() {
        manager.requestWhenInUseAuthorization()
        manager.allowsBackgroundLocationUpdates = authorized
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
    }
    func stopTracking() { manager.stopUpdatingLocation() }

    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        Task { @MainActor in
            self.location = locs.last
            let cbs = self.once; self.once = []
            cbs.forEach { $0(locs.last) }
        }
    }
    nonisolated func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            let cbs = self.once; self.once = []
            cbs.forEach { $0(nil) }
        }
    }
    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        Task { @MainActor in self.authorized = (s == .authorizedWhenInUse || s == .authorizedAlways) }
    }
}

// MARK: - Address search (suggestions limited to Greater London)

@MainActor
final class PlaceSearch: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var results: [MKLocalSearchCompletion] = []
    private let completer = MKLocalSearchCompleter()
    static let london = MKCoordinateRegion(center: .init(latitude: 51.507, longitude: -0.1278),
                                           span: .init(latitudeDelta: 0.5, longitudeDelta: 0.8))

    override init() {
        super.init()
        completer.delegate = self
        completer.region = Self.london
        completer.resultTypes = [.address, .pointOfInterest]
    }

    var query: String = "" {
        didSet { query.count < 2 ? (results = []) : (completer.queryFragment = query) }
    }

    func resolve(_ c: MKLocalSearchCompletion) async -> Place? {
        let req = MKLocalSearch.Request(completion: c)
        req.region = Self.london
        guard let item = try? await MKLocalSearch(request: req).start().mapItems.first else { return nil }
        return Place(name: c.title, coordinate: item.placemark.coordinate)
    }

    nonisolated func completerDidUpdateResults(_ c: MKLocalSearchCompleter) {
        let r = Array(c.results.prefix(6))
        Task { @MainActor in self.results = r }
    }
    nonisolated func completer(_ c: MKLocalSearchCompleter, didFailWithError error: Error) {}
}
