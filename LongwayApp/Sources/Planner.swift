import Foundation
import CoreLocation
import SwiftUI

// MARK: - What the app shows

struct Place: Equatable {
    var name: String
    var coordinate: CLLocationCoordinate2D
    static func == (a: Place, b: Place) -> Bool {
        a.name == b.name && a.coordinate.latitude == b.coordinate.latitude && a.coordinate.longitude == b.coordinate.longitude
    }
}

struct Step: Identifiable {
    enum Kind { case walk, ride }
    let id = UUID()
    var kind: Kind
    var title: String          // "Walk to Angel" / "Northern line"
    var detail: String         // "2.9 km" / "Towards Morden · 2 stops"
    var lineName: String?      // short label for the pill, e.g. "Northern", "73"
    var color: Color
    var start: Date
    var end: Date
    var meters: Double
    var path: [CLLocationCoordinate2D]
    var to: String             // where this step ends
    var minutes: Int { max(1, Int((end.timeIntervalSince(start) / 60).rounded())) }
}

struct Plan: Identifiable {
    enum Kind { case walkAll, mixed, fastest }
    let id = UUID()
    var kind: Kind
    var steps: [Step]
    var deadline: Date
    var sampleFraction: Double? = nil   // which sample point produced it (planning only)

    var leaveBy: Date { steps.first?.start ?? Date() }
    var arrival: Date { steps.last?.end ?? Date() }
    var walkMinutes: Int { steps.filter { $0.kind == .walk }.reduce(0) { $0 + $1.minutes } }
    var rideMinutes: Int { steps.filter { $0.kind == .ride }.reduce(0) { $0 + $1.minutes } }
    var walkMeters: Double { steps.filter { $0.kind == .walk }.reduce(0) { $0 + $1.meters } }
    var steps_: Int { Int((walkMeters / 0.76).rounded()) }   // average stride ≈ 76 cm
    var spareMinutes: Int { max(0, Int(deadline.timeIntervalSince(arrival) / 60)) }
    /// Where you get on transport (nil when you walk all the way).
    var hopOn: Step? { steps.first { $0.kind == .ride } }
    var hopOnPlace: String? {
        guard let i = steps.firstIndex(where: { $0.kind == .ride }), i > 0 else { return nil }
        return steps[i - 1].to
    }
    var allPoints: [CLLocationCoordinate2D] { steps.flatMap(\.path) }
}

struct PlanResult {
    var options: [Plan]        // most walking first
    var fastest: Plan?         // what a normal journey planner would give you
    var walkAllMinutes: Int?   // walking the whole way, if TfL could route it
    var tooLate: Bool          // even the fastest route misses the deadline
}

// MARK: - The planner

/// Finds routes that walk as much as possible and still arrive by the deadline.
///
/// 1. Walking the whole way fits? Then that's the answer.
/// 2. Otherwise, sample points along the walking route (0 %, 10 % … 90 % of the way). For each point,
///    ask TfL for the latest transport that still arrives on time from there. A point works if you
///    can walk to it before that transport leaves. Keep the ones that walk the most.
/// 3. Look a little further past the best point, to squeeze out the last few minutes of walking.
struct Planner {
    var buffer: TimeInterval = TimeInterval(Prefs.spareMinutes * 60)   // arrive with a few minutes to spare
    var progress: (Double) -> Void = { _ in }

    func plan(from: Place, to: Place, deadline: Date, now: Date = Date()) async throws -> PlanResult {
        let target = deadline.addingTimeInterval(-buffer)
        progress(0.05)

        async let walkReq = try? TfL.journeys(from: from.coordinate, to: to.coordinate, at: now, timeIs: .departing, modes: "walking")
        async let fastReq = try? TfL.journeys(from: from.coordinate, to: to.coordinate, at: now, timeIs: .departing, modes: TfL.transitModes)
        let (walkJs, fastJs) = await (walkReq, fastReq)
        progress(0.2)

        let fastest = fastJs?.min(by: { $0.arrivalDateTime < $1.arrivalDateTime }).map { makePlan(kind: .fastest, journey: $0, deadline: deadline) }

        // The walking route we'll sample along.
        var walkPath: [CLLocationCoordinate2D] = [from.coordinate, to.coordinate]
        var walkSeconds = Self.estimateWalkSeconds(from.coordinate, to.coordinate)
        var walkMeters = from.coordinate.distance(to: to.coordinate) * 1.25
        if let w = walkJs?.min(by: { $0.duration < $1.duration }) {
            let pts = w.legs.flatMap { $0.path?.coordinates ?? [] }
            if pts.count >= 2 { walkPath = pts }
            walkSeconds = TimeInterval(w.duration * 60)
            walkMeters = w.legs.compactMap(\.distance).reduce(0, +)
            if walkMeters == 0 { walkMeters = Self.length(walkPath) }
        }
        let walkAllMinutes = Int((walkSeconds / 60).rounded())

        // 1. Walk all the way?
        if now.addingTimeInterval(walkSeconds) <= target {
            var walkAll = Plan(kind: .walkAll, steps: [
                Step(kind: .walk, title: "Walk to \(to.name)", detail: Self.km(walkMeters), lineName: nil, color: Theme.walk,
                     start: target.addingTimeInterval(-walkSeconds), end: target, meters: walkMeters, path: walkPath, to: to.name)
            ], deadline: deadline)
            // Leave as late as you can; if that's in the past, leave now.
            if walkAll.steps[0].start < now {
                walkAll.steps[0].start = now
                walkAll.steps[0].end = now.addingTimeInterval(walkSeconds)
            }
            progress(1)
            return PlanResult(options: [walkAll], fastest: fastest, walkAllMinutes: walkAllMinutes, tooLate: false)
        }

        if let f = fastest, f.arrival > deadline {
            progress(1)
            return PlanResult(options: [], fastest: f, walkAllMinutes: walkAllMinutes, tooLate: true)
        }

        // 2. Sample hop-on points along the walk.
        let cumulative = Self.cumulative(walkPath)
        var candidates: [Plan] = []
        func trySamples(_ fractions: [Double], progressFrom p0: Double, to p1: Double) async {
            var done = 0
            await withTaskGroup(of: Plan?.self) { group in
                var it = fractions.makeIterator()
                var running = 0
                func addNext() -> Bool {
                    guard let f = it.next() else { return false }
                    group.addTask {
                        await self.candidate(fraction: f, path: walkPath, cumulative: cumulative, walkSeconds: walkSeconds,
                                             from: from, to: to, target: target, deadline: deadline, now: now)
                    }
                    return true
                }
                while running < 4, addNext() { running += 1 }
                for await plan in group {
                    done += 1
                    progress(p0 + (p1 - p0) * Double(done) / Double(max(1, fractions.count)))
                    if let plan { candidates.append(plan) }
                    _ = addNext()
                }
            }
        }
        await trySamples(stride(from: 0.0, through: 0.9, by: 0.1).map { $0 }, progressFrom: 0.2, to: 0.8)

        // 3. Squeeze: try a little further than the best point that worked.
        if let best = candidates.max(by: { $0.walkMinutes < $1.walkMinutes }),
           let bf = best.sampleFraction, bf < 0.95 {
            await trySamples([bf + 0.035, bf + 0.07].filter { $0 < 0.97 }, progressFrom: 0.8, to: 0.97)
        }
        progress(1)

        // Pick up to 3 options that differ in how much you walk.
        let sorted = candidates.sorted { ($0.walkMinutes, $0.leaveBy) > ($1.walkMinutes, $1.leaveBy) }
        var picked: [Plan] = []
        for p in sorted {
            if picked.contains(where: { abs($0.walkMinutes - p.walkMinutes) < 5 || $0.hopOnPlace == p.hopOnPlace }) { continue }
            picked.append(p)
            if picked.count == 3 { break }
        }
        if picked.isEmpty, let f = fastest { picked = [f] }
        return PlanResult(options: picked, fastest: fastest, walkAllMinutes: walkAllMinutes, tooLate: false)
    }

    private func candidate(fraction: Double, path: [CLLocationCoordinate2D], cumulative: [Double], walkSeconds: TimeInterval,
                           from: Place, to: Place, target: Date, deadline: Date, now: Date) async -> Plan? {
        let total = cumulative.last ?? 0
        let (point, slice) = Self.point(at: fraction * total, path: path, cumulative: cumulative)
        let walkFirst = walkSeconds * fraction
        guard let js = try? await TfL.journeys(from: point, to: to.coordinate, at: target, timeIs: .arriving, modes: TfL.transitModes)
        else { return nil }
        var best: Plan?
        for j in js where j.arrivalDateTime <= target && j.legs.contains(where: { !$0.isWalking }) {
            let leave = j.startDateTime.addingTimeInterval(-walkFirst)
            guard leave >= now.addingTimeInterval(-60) else { continue }
            var plan = makePlan(kind: .mixed, journey: j, deadline: deadline)
            if fraction > 0 {
                // Prepend (or merge into the first walk) the stretch you walk from home to the sample point.
                let meters = fraction * total
                if var first = plan.steps.first, first.kind == .walk {
                    first.start = leave
                    first.meters += meters
                    first.path = slice + first.path
                    plan.steps[0] = first
                } else {
                    plan.steps.insert(Step(kind: .walk, title: "Walk", detail: Self.km(meters), lineName: nil, color: Theme.walk,
                                           start: leave, end: j.startDateTime, meters: meters, path: slice, to: "your stop"), at: 0)
                }
                plan.steps[0].detail = Self.km(plan.steps[0].meters)
            }
            plan.sampleFraction = fraction
            if best == nil || plan.walkMinutes > best!.walkMinutes { best = plan }
        }
        return best
    }

    private func makePlan(kind: Plan.Kind, journey j: TfL.Journey, deadline: Date) -> Plan {
        var steps: [Step] = []
        for leg in j.legs {
            let toName = Self.clean(leg.arrivalPoint.commonName) ?? "your stop"
            let path = leg.path?.coordinates ?? [leg.departurePoint.coordinate, leg.arrivalPoint.coordinate].compactMap { $0 }
            if leg.isWalking {
                let meters = leg.distance ?? Self.length(path)
                if var last = steps.last, last.kind == .walk {          // merge back-to-back walks
                    last.end = leg.arrivalTime; last.meters += meters; last.path += path; last.to = toName
                    last.title = "Walk to \(toName)"; last.detail = Self.km(last.meters)
                    steps[steps.count - 1] = last
                } else {
                    steps.append(Step(kind: .walk, title: "Walk to \(toName)", detail: Self.km(meters), lineName: nil, color: Theme.walk,
                                      start: leg.departureTime, end: leg.arrivalTime, meters: meters, path: path, to: toName))
                }
            } else {
                let route = leg.routeOptions?.first
                let lineId = route?.lineIdentifier?.id ?? leg.mode.id
                let name = route?.name ?? leg.mode.id.capitalized
                let stops = max(0, (leg.path?.stopPoints?.count ?? 1) - 1)
                let (title, short) = Self.lineTitle(mode: leg.mode.id, name: name)
                steps.append(Step(kind: .ride, title: title,
                                  detail: "\(Self.clean(leg.departurePoint.commonName) ?? "") → \(toName)" + (stops > 0 ? " · \(stops) stop\(stops == 1 ? "" : "s")" : ""),
                                  lineName: short, color: Theme.lineColor(lineId: lineId, mode: leg.mode.id),
                                  start: leg.departureTime, end: leg.arrivalTime, meters: 0, path: path, to: toName))
            }
        }
        return Plan(kind: kind, steps: steps, deadline: deadline)
    }

    // MARK: Street-following walks

    /// Makes every walk on the map follow the streets. Any walk drawn with long straight jumps (TfL sometimes gives only
    /// its two ends, and the walk to a hop-on point can come from a coarse route) is asked again from TfL as a walking route.
    static func streetPaths(_ plan: Plan) async -> Plan {
        var out = plan
        await withTaskGroup(of: (Int, [CLLocationCoordinate2D]?).self) { group in
            for (i, step) in plan.steps.enumerated() where step.kind == .walk && step.meters > 120 && needsStreets(step.path) {
                guard let a = step.path.first, let b = step.path.last else { continue }
                group.addTask {
                    let js = try? await TfL.journeys(from: a, to: b, at: max(step.start, Date()), timeIs: .departing, modes: "walking")
                    let pts = js?.min(by: { $0.duration < $1.duration })?.legs.flatMap { $0.path?.coordinates ?? [] }
                    return (i, (pts?.count ?? 0) >= 3 ? [a] + pts! + [b] : nil)
                }
            }
            for await (i, pts) in group { if let pts { out.steps[i].path = pts } }
        }
        return out
    }

    static func needsStreets(_ path: [CLLocationCoordinate2D]) -> Bool {
        guard path.count > 1 else { return false }
        for i in 1..<path.count where path[i - 1].distance(to: path[i]) > 220 { return true }
        return false
    }

    // MARK: Geometry helpers

    static func estimateWalkSeconds(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> TimeInterval {
        a.distance(to: b) * 1.25 / Prefs.pace.metersPerSecond      // streets are ~25 % longer than a straight line
    }
    static func cumulative(_ path: [CLLocationCoordinate2D]) -> [Double] {
        var out: [Double] = [0]
        for i in 1..<max(1, path.count) { out.append(out[i - 1] + path[i - 1].distance(to: path[i])) }
        return out
    }
    static func length(_ path: [CLLocationCoordinate2D]) -> Double { cumulative(path).last ?? 0 }
    static func point(at d: Double, path: [CLLocationCoordinate2D], cumulative c: [Double]) -> (CLLocationCoordinate2D, [CLLocationCoordinate2D]) {
        guard path.count > 1 else { return (path.first ?? .init(), path) }
        for i in 1..<path.count where c[i] >= d {
            let seg = c[i] - c[i - 1]
            let t = seg > 0 ? (d - c[i - 1]) / seg : 0
            let p = CLLocationCoordinate2D(latitude: path[i - 1].latitude + (path[i].latitude - path[i - 1].latitude) * t,
                                           longitude: path[i - 1].longitude + (path[i].longitude - path[i - 1].longitude) * t)
            return (p, Array(path[0..<i]) + [p])
        }
        return (path.last!, path)
    }
    static func km(_ m: Double) -> String {
        if Prefs.miles {
            let mi = m / 1609.34
            return mi < 0.2 ? "\(Int((m * 1.09361 / 10).rounded()) * 10) yd" : String(format: "%.1f mi", mi)
        }
        return m < 950 ? "\(Int((m / 10).rounded()) * 10) m" : String(format: "%.1f km", m / 1000)
    }
    static func clean(_ s: String?) -> String? {
        guard let s, !s.isEmpty else { return nil }
        return s.replacingOccurrences(of: " Underground Station", with: "")
            .replacingOccurrences(of: " Rail Station", with: "")
            .replacingOccurrences(of: " DLR Station", with: "")
            .replacingOccurrences(of: " (London)", with: "")
    }
    static func lineTitle(mode: String, name: String) -> (String, String) {
        switch mode {
        case "bus": return ("Bus \(name)", name)
        case "tube": return ("\(name) line", name)
        case "elizabeth-line": return ("Elizabeth line", "Elizabeth")
        case "overground": return (name.contains("Overground") ? name : "\(name) line", name)
        case "dlr": return ("DLR", "DLR")
        case "national-rail": return ("Train · \(name)", "Rail")
        case "tram": return ("Tram", "Tram")
        default: return (name, name)
        }
    }
}

extension CLLocationCoordinate2D {
    func distance(to o: CLLocationCoordinate2D) -> Double {
        CLLocation(latitude: latitude, longitude: longitude).distance(from: CLLocation(latitude: o.latitude, longitude: o.longitude))
    }
}
