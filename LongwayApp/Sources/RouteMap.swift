import SwiftUI
import CoreLocation
import GoogleMaps

/// The map. Google Maps restyled as a printed walking map; Longway draws its own when there's no key.
struct RouteMap: View {
    var plan: Plan?
    var from: Place?
    var to: Place?
    var me: CLLocationCoordinate2D?
    /// Space covered by panels on each side, so the route is framed in the part you can see.
    var insets: EdgeInsets
    /// Show the blue "you are here" dot (only once location is allowed, so the map never asks by itself).
    var showMe = false
    /// While walking: keep the camera close on you, turned the way you're heading.
    var follow = false
    /// Called when you move the map yourself, which pauses following.
    var onPan: () -> Void = {}

    static var hasGoogleKey: Bool {
        let k = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String ?? ""
        return !k.isEmpty && !k.hasPrefix("$(")
    }

    var body: some View {
        if Self.hasGoogleKey {
            GoogleRouteMap(plan: plan, from: from, to: to, me: me, insets: insets, showMe: showMe, follow: follow, onPan: onPan)
        } else {
            DrawnRouteMap(plan: plan, from: from, to: to, me: me, insets: insets)
        }
    }
}

// MARK: - Google Maps

struct GoogleRouteMap: UIViewRepresentable {
    var plan: Plan?
    var from: Place?
    var to: Place?
    var me: CLLocationCoordinate2D?
    var insets: EdgeInsets
    var showMe: Bool
    var follow: Bool
    var onPan: () -> Void

    func makeUIView(context: Context) -> GMSMapView {
        let opts = GMSMapViewOptions()
        opts.camera = GMSCameraPosition(latitude: 51.509, longitude: -0.118, zoom: 12.6)
        opts.backgroundColor = UIColor(Theme.paper)
        let map = GMSMapView(options: opts)
        map.isBuildingsEnabled = false
        map.isTrafficEnabled = false
        map.settings.compassButton = false
        map.settings.myLocationButton = false
        map.settings.tiltGestures = false
        map.settings.rotateGestures = false
        map.mapStyle = try? GMSMapStyle(jsonString: MapStyle.json)
        map.delegate = context.coordinator
        return map
    }

    func updateUIView(_ map: GMSMapView, context: Context) {
        if map.isMyLocationEnabled != showMe { map.isMyLocationEnabled = showMe }
        let pad = UIEdgeInsets(top: insets.top, left: insets.leading, bottom: insets.bottom, right: insets.trailing)
        let padChanged = map.padding != pad
        map.padding = pad
        let key = "\(plan?.id.uuidString ?? "-")|\(from?.name ?? "")|\(to?.name ?? "")"
        let changed = context.coordinator.drawnKey != key
        if changed {
            context.coordinator.drawnKey = key
            draw(on: map)
        }
        context.coordinator.onPan = onPan
        if follow {
            followMe(map, coordinator: context.coordinator)
        } else {
            if context.coordinator.following { context.coordinator.following = false; frame(map, coordinator: context.coordinator) }
            else if changed || padChanged { frame(map, coordinator: context.coordinator) }
        }
    }

    /// Close in on where you are (or the start of the walk, before there's a fix), heading up.
    private func followMe(_ map: GMSMapView, coordinator: Coordinator) {
        guard let target = me ?? plan?.steps.first?.path.first else { return }
        let last = coordinator.lastFollow
        if coordinator.following, let last, last.distance(to: target) < 3 { return }
        var heading = map.camera.bearing
        if let last, last.distance(to: target) > 4 { heading = last.bearing(to: target) }
        else if let next = plan?.steps.first?.path.dropFirst().first, last == nil { heading = target.bearing(to: next) }
        let first = !coordinator.following
        coordinator.following = true
        coordinator.lastFollow = target
        let cam = GMSCameraPosition(target: target, zoom: 17.2, bearing: heading, viewingAngle: 35)
        if first {
            CATransaction.begin(); CATransaction.setAnimationDuration(1.2)
            map.animate(to: cam)
            CATransaction.commit()
        } else {
            map.animate(to: cam)
        }
    }

    private func draw(on map: GMSMapView) {
        map.clear()
        if let plan {
            // rides first (thin, quiet), then the walks on top (bold, the point of the app)
            for step in plan.steps where step.kind == .ride && step.path.count > 1 {
                let path = GMSMutablePath(); step.path.forEach { path.add($0) }
                let casing = GMSPolyline(path: path); casing.strokeWidth = 7; casing.strokeColor = .white; casing.zIndex = 1; casing.map = map
                let line = GMSPolyline(path: path); line.strokeWidth = 4; line.strokeColor = UIColor(step.color); line.zIndex = 2; line.map = map
            }
            for step in plan.steps where step.kind == .walk && step.path.count > 1 {
                let path = GMSMutablePath(); step.path.forEach { path.add($0) }
                // a clean line with a thin white edge, so it reads from far away without blurring into a glow
                let casing = GMSPolyline(path: path); casing.strokeWidth = 7.5; casing.strokeColor = .white; casing.zIndex = 3; casing.map = map
                let line = GMSPolyline(path: path); line.strokeWidth = 4.5; line.strokeColor = UIColor(Theme.walk); line.zIndex = 4
                line.map = map
            }
            if let hop = plan.hopOn, let c = hop.path.first {
                pin(c, fill: .white, ring: UIColor(Theme.ink), size: 16).map = map
            }
        }
        if let from { pin(from.coordinate, fill: UIColor(Theme.walk), ring: .white, size: 20).map = map }
        if let to { flag(to.coordinate).map = map }
    }

    private func frame(_ map: GMSMapView, coordinator: Coordinator) {
        var bounds = GMSCoordinateBounds()
        (plan?.allPoints ?? []).forEach { bounds = bounds.includingCoordinate($0) }
        [from?.coordinate, to?.coordinate].compactMap { $0 }.forEach { bounds = bounds.includingCoordinate($0) }
        guard bounds.isValid else { return }
        // wait a beat so the map has its real size (it is 0×0 on the first pass)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            if bounds.northEast.latitude == bounds.southWest.latitude {
                map.animate(to: GMSCameraPosition(target: bounds.northEast, zoom: 14.5))
            } else {
                map.animate(with: GMSCameraUpdate.fit(bounds, withPadding: 36))
            }
        }
    }

    private func pin(_ c: CLLocationCoordinate2D, fill: UIColor, ring: UIColor, size: CGFloat) -> GMSMarker {
        let m = GMSMarker(position: c)
        m.icon = UIGraphicsImageRenderer(size: CGSize(width: size + 6, height: size + 6)).image { _ in
            let r = CGRect(x: 3, y: 3, width: size, height: size)
            ring.setFill(); UIBezierPath(ovalIn: r).fill()
            fill.setFill(); UIBezierPath(ovalIn: r.insetBy(dx: size * 0.22, dy: size * 0.22)).fill()
        }
        m.groundAnchor = CGPoint(x: 0.5, y: 0.5)
        m.zIndex = 10
        return m
    }

    /// The destination: a small ink flag, like a mark on a paper map.
    private func flag(_ c: CLLocationCoordinate2D) -> GMSMarker {
        let m = GMSMarker(position: c)
        m.icon = UIGraphicsImageRenderer(size: CGSize(width: 30, height: 38)).image { _ in
            let ink = UIColor(Theme.ink)
            ink.setFill()
            UIBezierPath(roundedRect: CGRect(x: 6, y: 4, width: 3, height: 32), cornerRadius: 1.5).fill()
            let f = UIBezierPath()
            f.move(to: CGPoint(x: 8, y: 4)); f.addLine(to: CGPoint(x: 28, y: 10)); f.addLine(to: CGPoint(x: 8, y: 17)); f.close()
            f.fill()
            UIColor.white.setFill(); UIBezierPath(ovalIn: CGRect(x: 3.5, y: 32, width: 8, height: 5)).fill()
            ink.setFill(); UIBezierPath(ovalIn: CGRect(x: 5, y: 33, width: 5, height: 3)).fill()
        }
        m.groundAnchor = CGPoint(x: 0.25, y: 0.92)
        m.zIndex = 11
        return m
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator: NSObject, GMSMapViewDelegate {
        var drawnKey = ""
        var following = false
        var lastFollow: CLLocationCoordinate2D?
        var onPan: () -> Void = {}
        func mapView(_ mapView: GMSMapView, willMove gesture: Bool) {
            guard gesture, following else { return }
            following = false
            lastFollow = nil
            DispatchQueue.main.async { self.onPan() }
        }
    }
}

/// Google's map restyled: warm paper land, sage parks, quiet grey-blue water, thin white streets,
/// almost no labels or icons. Parks keep their names: they're where the good walks are.
enum MapStyle {
    static let json = """
    [
     {"elementType":"geometry","stylers":[{"color":"#efe9dd"}]},
     {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
     {"elementType":"labels.text.fill","stylers":[{"color":"#8a847a"}]},
     {"elementType":"labels.text.stroke","stylers":[{"color":"#efe9dd"},{"weight":3}]},
     {"featureType":"administrative","elementType":"geometry","stylers":[{"visibility":"off"}]},
     {"featureType":"administrative.locality","elementType":"labels.text.fill","stylers":[{"color":"#5f5a52"}]},
     {"featureType":"administrative.neighborhood","elementType":"labels.text.fill","stylers":[{"color":"#a39c90"}]},
     {"featureType":"landscape.man_made","elementType":"geometry","stylers":[{"color":"#ebe4d6"}]},
     {"featureType":"landscape.natural","elementType":"geometry","stylers":[{"color":"#e6e3d0"}]},
     {"featureType":"poi","stylers":[{"visibility":"off"}]},
     {"featureType":"poi.park","stylers":[{"visibility":"on"}]},
     {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#d3e0c1"}]},
     {"featureType":"poi.park","elementType":"labels.text.fill","stylers":[{"color":"#6f8f5c"}]},
     {"featureType":"poi.park","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
     {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#fbf8f1"}]},
     {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#e2dacb"},{"weight":0.6}]},
     {"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#a39c90"}]},
     {"featureType":"road.highway","elementType":"geometry.fill","stylers":[{"color":"#f6efdf"}]},
     {"featureType":"road.highway","elementType":"geometry.stroke","stylers":[{"color":"#e0d5bf"}]},
     {"featureType":"road.local","elementType":"labels","stylers":[{"visibility":"off"}]},
     {"featureType":"transit","stylers":[{"visibility":"off"}]},
     {"featureType":"transit.line","elementType":"geometry","stylers":[{"visibility":"on"},{"color":"#dcd4c4"},{"weight":0.8}]},
     {"featureType":"water","elementType":"geometry","stylers":[{"color":"#bfd3d6"}]},
     {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#7f9da3"}]}
    ]
    """
}

// MARK: - Drawn map (no Google key, e.g. in development)

struct DrawnRouteMap: View {
    var plan: Plan?
    var from: Place?
    var to: Place?
    var me: CLLocationCoordinate2D?
    var insets: EdgeInsets

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0xEFE9DD)))
            var grid = Path()
            stride(from: CGFloat(-40), to: size.width + 40, by: 46).forEach { x in grid.move(to: .init(x: x, y: 0)); grid.addLine(to: .init(x: x + 60, y: size.height)) }
            stride(from: CGFloat(0), to: size.height + 40, by: 52).forEach { y in grid.move(to: .init(x: 0, y: y)); grid.addLine(to: .init(x: size.width, y: y - 30)) }
            ctx.stroke(grid, with: .color(Color(hex: 0xFBF8F1)), lineWidth: 4)
            ctx.fill(Path(ellipseIn: CGRect(x: size.width * 0.1, y: size.height * 0.12, width: size.width * 0.35, height: size.height * 0.12)), with: .color(Color(hex: 0xD3E0C1)))
            var river = Path()
            river.move(to: .init(x: 0, y: size.height * 0.58))
            river.addCurve(to: .init(x: size.width, y: size.height * 0.5), control1: .init(x: size.width * 0.35, y: size.height * 0.68), control2: .init(x: size.width * 0.6, y: size.height * 0.42))
            ctx.stroke(river, with: .color(Color(hex: 0xBFD3D6)), lineWidth: 24)

            let pts = (plan?.allPoints ?? []) + [from?.coordinate, to?.coordinate].compactMap { $0 }
            guard !pts.isEmpty else { return }
            let area = CGRect(x: insets.leading + 36, y: insets.top + 36, width: max(60, size.width - insets.leading - insets.trailing - 72),
                              height: max(60, size.height - insets.top - insets.bottom - 72))
            let project = projector(pts, into: area)
            for step in plan?.steps ?? [] where step.kind == .ride && step.path.count > 1 {
                var p = Path(); p.addLines(step.path.map(project))
                ctx.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                ctx.stroke(p, with: .color(step.color), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            }
            for step in plan?.steps ?? [] where step.kind == .walk && step.path.count > 1 {
                var p = Path(); p.addLines(step.path.map(project))
                ctx.stroke(p, with: .color(Theme.walk.opacity(0.18)), style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
                ctx.stroke(p, with: .color(Theme.walk), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            }
            func dot(_ c: CLLocationCoordinate2D, _ fill: Color, _ ring: Color, _ r: CGFloat) {
                let p = project(c)
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)), with: .color(ring))
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.56, y: p.y - r * 0.56, width: r * 1.12, height: r * 1.12)), with: .color(fill))
            }
            if let c = plan?.hopOn?.path.first { dot(c, .white, Theme.ink, 8) }
            if let f = from { dot(f.coordinate, Theme.walk, .white, 10) }
            if let t = to { dot(t.coordinate, Theme.ink, .white, 10) }
            if let me { dot(me, .blue, .white, 8) }
        }
    }

    private func projector(_ pts: [CLLocationCoordinate2D], into r: CGRect) -> (CLLocationCoordinate2D) -> CGPoint {
        let lats = pts.map(\.latitude), lons = pts.map(\.longitude)
        let k = cos(((lats.min()! + lats.max()!) / 2) * .pi / 180)
        let minX = lons.min()! * k, maxX = lons.max()! * k, minY = lats.min()!, maxY = lats.max()!
        let s = min(r.width / max(maxX - minX, 0.002), r.height / max(maxY - minY, 0.002))
        let ox = r.midX - (minX + maxX) / 2 * s, oy = r.midY + (minY + maxY) / 2 * s
        return { c in CGPoint(x: c.longitude * k * s + ox, y: oy - c.latitude * s) }
    }
}
