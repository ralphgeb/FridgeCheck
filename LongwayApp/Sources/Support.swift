import SwiftUI
import CoreLocation
import MapKit   // only for address search suggestions; the map itself is Google's

/// Longway's look: soft warm-grey pages, big white cards, friendly rounded numbers, and one warm colour for walking.
enum Theme {
    static let paper = Color(hex: 0xFAF6EF)      // page background: warm cream
    static let edge = Color(hex: 0xEAE2D6)       // card borders and their chunky bottom edge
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

    /// Flat orange (kept as a gradient type so it can stand in anywhere a fill style goes).
    static let sunset = LinearGradient(colors: [walk, walk], startPoint: .top, endPoint: .bottom)

    /// Big friendly numbers and titles.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .rounded) }
    static func label(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium) }

    /// A colour for a line when the timetable doesn't give one: London's official colours by name, else one per mode.
    static func lineColor(name: String, mode: String) -> Color {
        let london: [String: UInt32] = [
            "bakerloo": 0xB36305, "central": 0xE32017, "circle": 0xFFD300, "district": 0x00782A, "hammersmith & city": 0xF3A9BB,
            "jubilee": 0xA0A5A9, "metropolitan": 0x9B0056, "northern": 0x000000, "piccadilly": 0x003688, "victoria": 0x0098D4,
            "waterloo & city": 0x95CDBA, "elizabeth": 0x6950A1, "elizabeth line": 0x6950A1, "dlr": 0x00A4A7,
        ]
        if let hex = london[name.lowercased()] { return Color(hex: hex) }
        switch mode {
        case "BUS", "COACH": return Color(hex: 0xDC241F)
        case "TRAM": return Color(hex: 0x84B817)
        case "SUBWAY", "METRO": return Color(hex: 0x2B5BD7)
        case "FERRY": return Color(hex: 0x1C9AD6)
        default: return Color(hex: 0x5A6470)
        }
    }
}

/// A small section title in plain sentence case.
struct Eyebrow: View {
    let text: String
    var color: Color = Theme.muted
    init(_ text: String, color: Color = Theme.muted) { self.text = text; self.color = color }
    var body: some View { Text(text).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(color) }
}

/// The chunky look: a flat fill, a 2 pt border and a solid edge underneath, like something you could press.
struct Chunky: ViewModifier {
    var fill: Color = Theme.card
    var edge: Color = Theme.edge
    var radius: CGFloat = 24
    var depth: CGFloat = 4
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(edge, lineWidth: 2))
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(edge).offset(y: depth))
            .padding(.bottom, depth)
    }
}
extension View {
    func chunky(_ fill: Color = Theme.card, edge: Color = Theme.edge, radius: CGFloat = 24, depth: CGFloat = 4) -> some View {
        modifier(Chunky(fill: fill, edge: edge, radius: radius, depth: depth))
    }
}

/// Big pressable buttons: a flat colour with a darker edge below that disappears as you press it down.
struct ChunkyButtonStyle: ButtonStyle {
    var fill: Color = Theme.walk
    var edge: Color = Theme.walkDeep
    var text: Color = .white
    var radius: CGFloat = 18
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .font(.system(size: 18, weight: .heavy, design: .rounded))
            .foregroundStyle(text)
            .frame(maxWidth: .infinity).frame(height: 56)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .offset(y: down ? 4 : 0)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(edge).offset(y: 4))
            .padding(.bottom, 4)
            .animation(.snappy(duration: 0.12), value: down)
            .sensoryFeedback(.impact(weight: .light), trigger: down)
    }
}

/// A white card with a chunky edge, the building block of every non-map page.
struct Card<Content: View>: View {
    var padding: CGFloat = 22
    var fill: Color = Theme.card
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .chunky(fill, radius: 28)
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
    @Published var location: CLLocation? { didSet { if let c = location?.coordinate { Self.last = c } } }
    /// Where you were last seen, for nearby search results.
    nonisolated(unsafe) static var last: CLLocationCoordinate2D?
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

// MARK: - Address search (anywhere; nearby results first once we know where you are)

@MainActor
final class PlaceSearch: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var results: [MKLocalSearchCompletion] = []
    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        if let here = LocationService.last { completer.region = MKCoordinateRegion(center: here, latitudinalMeters: 60_000, longitudinalMeters: 60_000) }
        completer.resultTypes = [.address, .pointOfInterest]
    }

    var query: String = "" {
        didSet { query.count < 2 ? (results = []) : (completer.queryFragment = query) }
    }

    func resolve(_ c: MKLocalSearchCompletion) async -> Place? {
        let req = MKLocalSearch.Request(completion: c)
        if let here = LocationService.last { req.region = MKCoordinateRegion(center: here, latitudinalMeters: 60_000, longitudinalMeters: 60_000) }
        guard let item = try? await MKLocalSearch(request: req).start().mapItems.first else { return nil }
        return Place(name: c.title, coordinate: item.placemark.coordinate)
    }

    nonisolated func completerDidUpdateResults(_ c: MKLocalSearchCompleter) {
        let r = Array(c.results.prefix(6))
        Task { @MainActor in self.results = r }
    }
    nonisolated func completer(_ c: MKLocalSearchCompleter, didFailWithError error: Error) {}
}
