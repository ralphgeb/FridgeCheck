import SwiftUI
import GoogleMaps
import CoreLocation

@main
struct AmbleApp: App {
    @StateObject private var model = AppModel()

    init() {
        if RouteMap.hasGoogleKey, let key = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String {
            GMSServices.provideAPIKey(key)
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let duo = DuoMode.fromArguments {
                    DuoFrame(mode: duo, root: Root().environmentObject(model).tint(Theme.walk)).ignoresSafeArea()
                } else {
                    Root().environmentObject(model).tint(Theme.walk)
                }
            }
            .onAppear { Demo.applyLaunchArguments(to: model) }
        }
    }
}

/// Sample journeys for screenshots and App Review (launch with -demo, -demoLive or -demoForm).
enum Demo {
    /// -scrollResult / -scrollProgress: start scrolled to the bottom (for screenshots).
    static var scrollToBottom: Bool {
        let a = ProcessInfo.processInfo.arguments
        return a.contains("-scrollResult") || a.contains("-scrollProgress")
    }

    @MainActor static func applyLaunchArguments(to model: AppModel) {
        let args = ProcessInfo.processInfo.arguments
        // Screenshots skip the welcome unless asked for with -intro.
        if args.contains("-intro") { UserDefaults.standard.set(false, forKey: Prefs.introKey) }
        else if args.contains(where: { $0.hasPrefix("-demo") || $0 == "-tab" || $0 == "-liveTest" }) {
            UserDefaults.standard.set(true, forKey: Prefs.introKey)
        }
        if let i = args.firstIndex(of: "-liveTest") {
            // Plans a real journey with TfL: -liveTest [minutes]
            let minutes = args.count > i + 1 ? Int(args[i + 1]) ?? 60 : 60
            var (from, to, _) = sample()
            // -liveCity paris|nyc|tokyo|berlin tries another city.
            if let k = args.firstIndex(of: "-liveCity"), args.count > k + 1 {
                let trips: [String: (Place, Place)] = [
                    "paris": (Place(name: "Place d'Italie", coordinate: c(48.8310, 2.3557)), Place(name: "Gare du Nord", coordinate: c(48.8809, 2.3553))),
                    "nyc": (Place(name: "Washington Square", coordinate: c(40.7308, -73.9973)), Place(name: "Central Park Zoo", coordinate: c(40.7678, -73.9718))),
                    "tokyo": (Place(name: "Shibuya", coordinate: c(35.6580, 139.7016)), Place(name: "Tokyo Station", coordinate: c(35.6812, 139.7671))),
                    "berlin": (Place(name: "Kreuzberg", coordinate: c(52.4986, 13.4030)), Place(name: "Brandenburger Tor", coordinate: c(52.5163, 13.3777))),
                ]
                if let t = trips[args[k + 1]] { (from, to) = t }
            }
            model.from = from; model.to = to; model.useMyLocation = false
            model.deadline = AppModel.roundedNow(plus: minutes)
            Task { await model.findRoute() }
            return
        }
        if let i = args.firstIndex(of: "-tab"), args.count > i + 1 { model.tab = Int(args[i + 1]) ?? 0 }
        if args.contains("-demoWalks") { WalkLog.shared.replaceAll(sampleWalks()) }
        guard args.contains(where: { $0.hasPrefix("-demo") && $0 != "-demoWalks" }) else { return }
        let (from, to, result) = sample()
        model.from = from
        model.to = to
        model.useMyLocation = false
        model.deadline = result.options[0].deadline
        if args.contains("-demoForm") { model.phase = .form; return }
        if args.contains("-demoPlanning") { model.phase = .planning; model.progress = 0.55; return }
        model.result = result
        model.phase = .result
        // Draw the sample walks along real streets, as a real plan does.
        Task {
            var r = result
            for i in r.options.indices { r.options[i] = await Planner.streetPaths(r.options[i]) }
            if let f = r.fastest { r.fastest = await Planner.streetPaths(f) }
            if model.result != nil { model.result = r }
        }
        if args.contains("-demoFollow") {          // a real walk start, following the simulator's location
            model.startWalking()
        } else if args.contains("-demoLive") {
            model.phase = .live
            model.live = .init(aheadMinutes: 3, target: "Kennington", catchText: "Catch the Northern line at \(result.options[0].steps[1].start.hm)",
                               remainingMeters: 1240)
        }
    }

    static func sampleWalks() -> [WalkRecord] {
        let cal = Calendar(identifier: .iso8601)
        let start = cal.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        func day(_ d: Int, _ h: Int) -> Date { cal.date(byAdding: .minute, value: d * 1440 + h * 60, to: start)! }
        let today = max(0, min(6, cal.dateComponents([.day], from: start, to: Date()).day ?? 0))
        let all = [
            WalkRecord(date: day(0, 8), from: "Clapham Common", to: "King's Cross", walkMinutes: 42, meters: 3650, extraMinutes: 37),
            WalkRecord(date: day(0, 18), from: "King's Cross", to: "Clapham Common", walkMinutes: 31, meters: 2700, extraMinutes: 24),
            WalkRecord(date: day(1, 8), from: "Clapham Common", to: "Shoreditch", walkMinutes: 38, meters: 3300, extraMinutes: 29),
            WalkRecord(date: day(2, 9), from: "Clapham Common", to: "Soho", walkMinutes: 55, meters: 4600, extraMinutes: 46),
            WalkRecord(date: day(3, 8), from: "Clapham Common", to: "King's Cross", walkMinutes: 40, meters: 3500, extraMinutes: 35),
            WalkRecord(date: day(4, 19), from: "Brixton", to: "Borough Market", walkMinutes: 27, meters: 2300, extraMinutes: 18),
        ]
        let older = (1...14).map { i in
            WalkRecord(date: cal.date(byAdding: .day, value: -i * 2, to: start)!, from: "Clapham Common", to: "King's Cross",
                       walkMinutes: 38, meters: 3300, extraMinutes: 30, extraMeters: 2400)
        }
        return Array(all.filter { cal.dateComponents([.day], from: start, to: $0.date).day! <= today }.reversed()) + older
    }

    static func c(_ lat: Double, _ lon: Double) -> CLLocationCoordinate2D { .init(latitude: lat, longitude: lon) }

    static func sample() -> (Place, Place, PlanResult) {
        let now = Date()
        let start = Date(timeIntervalSinceReferenceDate: (now.timeIntervalSinceReferenceDate / 300).rounded(.up) * 300)
        let deadline = start.addingTimeInterval(60 * 60)
        func t(_ m: Double) -> Date { start.addingTimeInterval(m * 60) }
        let from = Place(name: "Clapham Common", coordinate: c(51.4618, -0.1384))
        let to = Place(name: "King's Cross", coordinate: c(51.5320, -0.1233))
        let walk = Theme.walk
        let northern = Theme.lineColor(name: "Northern", mode: "SUBWAY")
        let victoria = Theme.lineColor(name: "Victoria", mode: "SUBWAY")

        let claphamRoad = [c(51.4618, -0.1384), c(51.4636, -0.1340), c(51.4650, -0.1300), c(51.4688, -0.1262), c(51.4723, -0.1228),
                           c(51.4770, -0.1180), c(51.4819, -0.1126), c(51.4852, -0.1090), c(51.4884, -0.1053)]
        let bankBranch = [c(51.4884, -0.1053), c(51.4943, -0.1001), c(51.5011, -0.0943), c(51.5052, -0.0864), c(51.5133, -0.0886),
                          c(51.5186, -0.0886), c(51.5263, -0.0873), c(51.5322, -0.1058), c(51.5304, -0.1238)]
        let arrive = [c(51.5304, -0.1238), c(51.5313, -0.1236), c(51.5320, -0.1233)]

        let longest = Plan(kind: .mixed, steps: [
            Step(kind: .walk, title: "Walk to Kennington", detail: "3.4 km", lineName: nil, color: walk, start: t(0), end: t(39), meters: 3400, path: claphamRoad, to: "Kennington"),
            Step(kind: .ride, title: "Northern line", detail: "Kennington → King's Cross St. Pancras · 8 stops", lineName: "Northern", color: northern, start: t(40), end: t(54), meters: 0, path: bankBranch, to: "King's Cross St. Pancras"),
            Step(kind: .walk, title: "Walk to King's Cross", detail: "250 m", lineName: nil, color: walk, start: t(54), end: t(57), meters: 250, path: arrive, to: "King's Cross"),
        ], deadline: deadline)

        let victoriaLine = [c(51.4723, -0.1228), c(51.4861, -0.1253), c(51.4893, -0.1334), c(51.4965, -0.1447), c(51.5067, -0.1428),
                            c(51.5152, -0.1415), c(51.5247, -0.1384), c(51.5282, -0.1337), c(51.5304, -0.1238)]
        let middle = Plan(kind: .mixed, steps: [
            Step(kind: .walk, title: "Walk to Stockwell", detail: "1.6 km", lineName: nil, color: walk, start: t(4), end: t(24), meters: 1600, path: Array(claphamRoad[0...4]), to: "Stockwell"),
            Step(kind: .ride, title: "Victoria line", detail: "Stockwell → King's Cross St. Pancras · 8 stops", lineName: "Victoria", color: victoria, start: t(25), end: t(41), meters: 0, path: victoriaLine, to: "King's Cross St. Pancras"),
            Step(kind: .walk, title: "Walk to King's Cross", detail: "250 m", lineName: nil, color: walk, start: t(41), end: t(44), meters: 250, path: arrive, to: "King's Cross"),
        ], deadline: deadline)

        let fastest = Plan(kind: .fastest, steps: [
            Step(kind: .walk, title: "Walk to Clapham Common", detail: "120 m", lineName: nil, color: walk, start: t(0), end: t(2), meters: 120, path: [claphamRoad[0], claphamRoad[0]], to: "Clapham Common"),
            Step(kind: .ride, title: "Northern line", detail: "Clapham Common → King's Cross St. Pancras · 11 stops", lineName: "Northern", color: northern, start: t(3), end: t(25), meters: 0, path: claphamRoad + Array(bankBranch.dropFirst()), to: "King's Cross St. Pancras"),
            Step(kind: .walk, title: "Walk to King's Cross", detail: "250 m", lineName: nil, color: walk, start: t(25), end: t(28), meters: 250, path: arrive, to: "King's Cross"),
        ], deadline: deadline)

        return (from, to, PlanResult(options: [longest, middle], fastest: fastest, walkAllMinutes: 92, tooLate: false))
    }
}
