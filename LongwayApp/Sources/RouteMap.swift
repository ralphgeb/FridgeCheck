import SwiftUI
import CoreLocation
import GoogleMaps

/// The map behind everything. Google Maps when a key is set; otherwise Longway draws a simple map itself.
struct RouteMap: View {
    var plan: Plan?
    var from: Place?
    var to: Place?
    var me: CLLocationCoordinate2D?
    var bottomInset: CGFloat

    static var hasGoogleKey: Bool {
        let k = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String ?? ""
        return !k.isEmpty && !k.hasPrefix("$(")
    }

    var body: some View {
        if Self.hasGoogleKey {
            GoogleRouteMap(plan: plan, from: from, to: to, me: me, bottomInset: bottomInset).ignoresSafeArea()
        } else {
            DrawnRouteMap(plan: plan, from: from, to: to, me: me, bottomInset: bottomInset).ignoresSafeArea()
        }
    }
}

// MARK: - Google Maps

struct GoogleRouteMap: UIViewRepresentable {
    var plan: Plan?
    var from: Place?
    var to: Place?
    var me: CLLocationCoordinate2D?
    var bottomInset: CGFloat

    func makeUIView(context: Context) -> GMSMapView {
        let opts = GMSMapViewOptions()
        opts.camera = GMSCameraPosition(latitude: 51.515, longitude: -0.12, zoom: 12.5)
        let map = GMSMapView(options: opts)
        map.isMyLocationEnabled = true
        map.settings.compassButton = false
        map.settings.myLocationButton = false
        map.mapStyle = try? GMSMapStyle(jsonString: Self.style)
        return map
    }

    func updateUIView(_ map: GMSMapView, context: Context) {
        map.padding = UIEdgeInsets(top: 60, left: 24, bottom: bottomInset + 16, right: 24)
        let key = "\(plan?.id.uuidString ?? "-")|\(from?.name ?? "")|\(to?.name ?? "")"
        guard context.coordinator.drawnKey != key else { return }
        context.coordinator.drawnKey = key
        map.clear()

        var bounds = GMSCoordinateBounds()
        if let plan {
            for step in plan.steps where step.path.count > 1 {
                let path = GMSMutablePath()
                step.path.forEach { path.add($0); bounds = bounds.includingCoordinate($0) }
                let line = GMSPolyline(path: path)
                if step.kind == .walk {
                    line.strokeWidth = 6
                    let green = UIColor(Theme.walk)
                    line.spans = GMSStyleSpans(path, [GMSStrokeStyle.solidColor(green), GMSStrokeStyle.solidColor(.clear)], [12, 8], .rhumb)
                } else {
                    line.strokeWidth = 7
                    line.strokeColor = UIColor(step.color)
                }
                line.map = map
            }
            if let hop = plan.hopOn, let c = hop.path.first {
                marker(c, color: UIColor(Theme.ink), size: 14).map = map
            }
        }
        if let from { marker(from.coordinate, color: UIColor(Theme.walk), size: 20).map = map; bounds = bounds.includingCoordinate(from.coordinate) }
        if let to { marker(to.coordinate, color: UIColor(Theme.accent), size: 20).map = map; bounds = bounds.includingCoordinate(to.coordinate) }
        if bounds.isValid, from != nil || to != nil {
            map.animate(with: GMSCameraUpdate.fit(bounds, withPadding: 40))
        }
    }

    private func marker(_ c: CLLocationCoordinate2D, color: UIColor, size: CGFloat) -> GMSMarker {
        let m = GMSMarker(position: c)
        let r = UIGraphicsImageRenderer(size: CGSize(width: size + 8, height: size + 8))
        m.icon = r.image { ctx in
            let rect = CGRect(x: 4, y: 4, width: size, height: size)
            ctx.cgContext.setShadow(offset: CGSize(width: 0, height: 1), blur: 4, color: UIColor.black.withAlphaComponent(0.3).cgColor)
            UIColor.white.setFill(); UIBezierPath(ovalIn: rect).fill()
            color.setFill(); UIBezierPath(ovalIn: rect.insetBy(dx: size * 0.2, dy: size * 0.2)).fill()
        }
        m.groundAnchor = CGPoint(x: 0.5, y: 0.5)
        return m
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var drawnKey = "" }

    /// A calm, light style: muted roads, green parks, less clutter.
    static let style = """
    [{"featureType":"poi","elementType":"labels","stylers":[{"visibility":"off"}]},
     {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#cfe8d6"}]},
     {"featureType":"poi.park","elementType":"labels.text","stylers":[{"visibility":"on"},{"color":"#4c8a63"}]},
     {"featureType":"landscape","elementType":"geometry","stylers":[{"color":"#f4f1ea"}]},
     {"featureType":"road","elementType":"geometry","stylers":[{"color":"#ffffff"}]},
     {"featureType":"road.arterial","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
     {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#f3e6c9"}]},
     {"featureType":"transit.line","elementType":"geometry","stylers":[{"color":"#d9d4c8"}]},
     {"featureType":"water","elementType":"geometry","stylers":[{"color":"#bcd9ea"}]}]
    """
}

// MARK: - Drawn map (used when there's no Google key, e.g. in development)

struct DrawnRouteMap: View {
    var plan: Plan?
    var from: Place?
    var to: Place?
    var me: CLLocationCoordinate2D?
    var bottomInset: CGFloat

    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.95, green: 0.94, blue: 0.91)))
                // a faint street grid
                var grid = Path()
                stride(from: CGFloat(-40), to: size.width + 40, by: 46).forEach { x in grid.move(to: .init(x: x, y: 0)); grid.addLine(to: .init(x: x + 60, y: size.height)) }
                stride(from: CGFloat(0), to: size.height, by: 52).forEach { y in grid.move(to: .init(x: 0, y: y)); grid.addLine(to: .init(x: size.width, y: y - 30)) }
                ctx.stroke(grid, with: .color(.white), lineWidth: 5)
                // a park and the river, for a sense of place
                ctx.fill(Path(ellipseIn: CGRect(x: size.width * 0.1, y: size.height * 0.12, width: size.width * 0.35, height: size.height * 0.12)), with: .color(Color(red: 0.81, green: 0.91, blue: 0.84)))
                var river = Path()
                river.move(to: .init(x: 0, y: size.height * 0.58))
                river.addCurve(to: .init(x: size.width, y: size.height * 0.5), control1: .init(x: size.width * 0.35, y: size.height * 0.68), control2: .init(x: size.width * 0.6, y: size.height * 0.42))
                ctx.stroke(river, with: .color(Color(red: 0.74, green: 0.85, blue: 0.92)), lineWidth: 26)

                let pts = (plan?.allPoints ?? []) + [from?.coordinate, to?.coordinate].compactMap { $0 }
                guard !pts.isEmpty else { return }
                let area = CGRect(x: 36, y: 70, width: size.width - 72, height: max(80, size.height - bottomInset - 110))
                let project = projector(pts, into: area)
                for step in plan?.steps ?? [] where step.path.count > 1 {
                    var p = Path()
                    p.addLines(step.path.map(project))
                    if step.kind == .walk {
                        ctx.stroke(p, with: .color(Theme.walk), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round, dash: [2, 11]))
                    } else {
                        ctx.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
                        ctx.stroke(p, with: .color(step.color), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                    }
                }
                func dot(_ c: CLLocationCoordinate2D, _ color: Color, _ r: CGFloat) {
                    let p = project(c)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)), with: .color(.white))
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.6, y: p.y - r * 0.6, width: r * 1.2, height: r * 1.2)), with: .color(color))
                }
                if let c = plan?.hopOn?.path.first { dot(c, Theme.ink, 8) }
                if let f = from { dot(f.coordinate, Theme.walk, 11) }
                if let t = to { dot(t.coordinate, Theme.accent, 11) }
                if let me { dot(me, .blue, 8) }
            }
        }
    }

    private func projector(_ pts: [CLLocationCoordinate2D], into r: CGRect) -> (CLLocationCoordinate2D) -> CGPoint {
        let lats = pts.map(\.latitude), lons = pts.map(\.longitude)
        let midLat = ((lats.min()! + lats.max()!) / 2) * .pi / 180
        let k = cos(midLat)
        let minX = lons.min()! * k, maxX = lons.max()! * k
        let minY = lats.min()!, maxY = lats.max()!
        let w = max(maxX - minX, 0.002), h = max(maxY - minY, 0.002)
        let s = min(r.width / w, r.height / h)
        let ox = r.midX - (minX + maxX) / 2 * s, oy = r.midY + (minY + maxY) / 2 * s
        return { c in CGPoint(x: c.longitude * k * s + ox, y: oy - c.latitude * s) }
    }
}
