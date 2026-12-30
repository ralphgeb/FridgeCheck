import Combine
import SwiftUI
import CoreLocation

@MainActor
final class AppModel: ObservableObject {
    enum Phase: Equatable { case form, planning, result, live }

    @Published var phase: Phase = .form
    @Published var from: Place?
    @Published var to: Place?
    @Published var useMyLocation = true
    @Published var deadline: Date = AppModel.roundedNow(plus: 60)
    @Published var progress: Double = 0
    @Published var error: String?
    @Published var result: PlanResult?
    @Published var selected = 0
    @Published var live: LiveStatus?
    @Published var tab = 0                 // 0 Plan, 1 Walks, 2 Settings

    let location = LocationService()
    /// Where you are now, published so the map can follow you while you walk.
    @Published var here: CLLocationCoordinate2D?
    /// The map follows you while walking, until you move it yourself.
    @Published var following = true
    private var hereSink: AnyCancellable?
    private var liveTimer: Timer?

    /// What you can pick from: the long ways (most walking first), then always the quickest way, for comparison.
    var choices: [Plan] {
        guard let r = result, !r.tooLate else { return [] }
        var c = r.options
        if let f = r.fastest, !c.contains(where: { $0.kind == .fastest }) { c.append(f) }
        return c
    }
    var plan: Plan? { choices.indices.contains(selected) ? choices[selected] : nil }

    static func roundedNow(plus minutes: Int) -> Date {
        let t = Date().addingTimeInterval(TimeInterval(minutes * 60))
        let r = (t.timeIntervalSinceReferenceDate / 300).rounded(.up) * 300
        return Date(timeIntervalSinceReferenceDate: r)
    }

    func findRoute() async {
        error = nil
        if useMyLocation {
            guard let here = await location.current() else {
                error = "Couldn't find where you are. Allow location, or type a start address."
                return
            }
            from = Place(name: "Your location", coordinate: here.coordinate)
        }
        guard let from, let to else { error = "Choose where you're going."; return }
        guard deadline > Date().addingTimeInterval(5 * 60) else { error = "Pick an arrival time at least 5 minutes from now."; return }
        phase = .planning
        progress = 0
        do {
            let planner = Planner(progress: { p in Task { @MainActor in self.progress = max(self.progress, p) } })
            var r = try await planner.plan(from: from, to: to, deadline: deadline)
            // Walks drawn along the streets, not as straight lines.
            r.options = await withTaskGroup(of: (Int, Plan).self) { g in
                for (i, p) in r.options.enumerated() { g.addTask { (i, await Planner.streetPaths(p)) } }
                var out = r.options
                for await (i, p) in g { out[i] = p }
                return out
            }
            if let f = r.fastest { r.fastest = await Planner.streetPaths(f) }
            result = r
            selected = 0
            phase = .result
        } catch {
            self.error = error.localizedDescription
            phase = .form
        }
    }

    // MARK: Live walking

    struct LiveStatus: Equatable {
        var aheadMinutes: Int          // positive = ahead of schedule, negative = behind
        var target: String             // where you're walking to now
        var catchText: String          // "Catch the Northern line at 18:14"
        var remainingMeters: Double
    }

    func startWalking() {
        guard let plan else { return }
        WalkLog.shared.add(WalkRecord(date: Date(), from: from?.name ?? "Start", to: to?.name ?? "Destination",
                                      walkMinutes: plan.walkMinutes, meters: plan.walkMeters,
                                      extraMinutes: max(0, plan.walkMinutes - (result?.fastest?.walkMinutes ?? 0)),
                                      extraMeters: max(0, plan.walkMeters - (result?.fastest?.walkMeters ?? 0))))
        phase = .live
        following = true
        if hereSink == nil {
            hereSink = location.$location.sink { [weak self] l in
                guard let self, let c = l?.coordinate else { return }
                self.here = c
                if self.phase == .live { self.updateLive() }
            }
        }
        location.startTracking()
        updateLive()
        liveTimer?.invalidate()
        liveTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in Task { @MainActor in self.updateLive() } }
    }

    func stopWalking() {
        liveTimer?.invalidate()
        location.stopTracking()
        live = nil
        phase = .result
    }

    func replanFromHere() async {
        stopWalking()
        useMyLocation = true
        await findRoute()
    }

    func updateLive() {
        guard let plan, let first = plan.steps.first else { return }
        // Where the first walk ends and when you need to be there.
        let target = first.path.last ?? to?.coordinate ?? CLLocationCoordinate2D()
        let mustArrive = first.end
        let here = location.location?.coordinate ?? first.path.first ?? target
        let remaining = here.distance(to: target) * 1.25
        let eta = Date().addingTimeInterval(remaining / Prefs.pace.metersPerSecond)
        let ahead = Int((mustArrive.timeIntervalSince(eta) / 60).rounded(.down))
        let catchText: String
        if let hop = plan.hopOn {
            catchText = "Catch the \(hop.title) at \(hop.start.hm)"
        } else {
            catchText = "Arrive by \(plan.deadline.hm)"
        }
        live = LiveStatus(aheadMinutes: ahead, target: first.to, catchText: catchText, remainingMeters: remaining)
    }
}
