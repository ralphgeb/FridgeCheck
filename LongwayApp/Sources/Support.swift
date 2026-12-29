import SwiftUI
import CoreLocation
import MapKit   // only for address search suggestions; the map itself is Google's

/// Longway's look: soft warm-grey pages, big white cards, friendly rounded numbers, and one warm colour for walking.
enum Theme {
    static let paper = Color(hex: 0xF3F1EE)      // page background
    static let card = Color.white                // cards and panels
    static let bg = paper
    static let ink = Color(hex: 0x17191A)
    static let muted = Color(hex: 0x8B8985)
    static let faint = Color(hex: 0xB9B6B0)
    static let line = Color(hex: 0x17191A).opacity(0.08)   // hairlines
    static let walk = Color(hex: 0xEE5B2F)       // warm vermilion: the walk, always
    static let walkDeep = Color(hex: 0xC2441E)
    static let walkSoft = Color(hex: 0xFDE6DC)
    static let sun = Color(hex: 0xFFB547)        // the warm end of the sunset gradient
    static let park = Color(hex: 0x4FA66A)       // green, for health and "on track"
    static let parkSoft = Color(hex: 0xDDF1E2)
    static let sky = Color(hex: 0xDCEAF5)
    static let lilac = Color(hex: 0xF3E3F6)
    static let butter = Color(hex: 0xFBF1DA)
    static let accent = ink

    static let sunset = LinearGradient(colors: [sun, walk], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Big friendly numbers and titles.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .rounded) }
    static func label(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium) }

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
    var body: some View { Text(text.uppercased()).font(Theme.label()).tracking(0.6).foregroundStyle(color) }
}

/// A white card with big soft corners, the building block of every non-map page.
struct Card<Content: View>: View {
    var padding: CGFloat = 22
    var fill: Color = Theme.card
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: .black.opacity(0.035), radius: 14, y: 4)
    }
}

/// "42 min": a giant number with a smaller unit beside it.
struct BigNumber: View {
    let value: String
    var unit: String = ""
    var size: CGFloat = 72
    var color: Color = Theme.ink
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(value).font(Theme.display(size, .heavy)).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
            if !unit.isEmpty { Text(unit).font(Theme.display(size * 0.42, .bold)) }
        }
        .foregroundStyle(color)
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
