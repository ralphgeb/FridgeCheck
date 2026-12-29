import SwiftUI
import CoreLocation
import MapKit   // only for address search suggestions; the map itself is Google's

/// Longway's look: a printed walking map. Warm paper, ink, sage parks, and one loud colour for the walk.
enum Theme {
    static let paper = Color(hex: 0xF2EDE3)      // page background
    static let card = Color(hex: 0xFBF8F1)       // panels
    static let bg = paper
    static let ink = Color(hex: 0x1E211F)
    static let muted = Color(hex: 0x6E6A63)
    static let faint = Color(hex: 0xA8A298)
    static let line = Color(hex: 0x1E211F).opacity(0.10)   // hairlines
    static let walk = Color(hex: 0xE4572E)       // vermilion: the walk, always
    static let walkDeep = Color(hex: 0xB83F1C)
    static let walkSoft = Color(hex: 0xF8DFD3)
    static let park = Color(hex: 0x5E8A4E)       // sage, for "greener way" touches
    static let parkSoft = Color(hex: 0xDCE6CF)
    static let accent = ink                      // the destination pin

    static func serif(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .serif) }
    static func label(_ size: CGFloat = 11) -> Font { .system(size: size, weight: .semibold) }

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
            default: hex = 0x5A6470
            }
        }
        return Color(hex: hex)
    }
}

/// Small uppercase label, Longway's section marker.
struct Eyebrow: View {
    let text: String
    var color: Color = Theme.muted
    init(_ text: String, color: Color = Theme.muted) { self.text = text; self.color = color }
    var body: some View { Text(text.uppercased()).font(Theme.label()).tracking(1.2).foregroundStyle(color) }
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
