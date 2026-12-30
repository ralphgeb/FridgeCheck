import SwiftUI
import AppKit

// Draws Lamlim's app icon: a woven Sadu basket overflowing with things, on turquoise tiles.
// swiftc -parse-as-library -o /tmp/lamlim-icon tools/make_icon.swift && /tmp/lamlim-icon Sources/Assets.xcassets/AppIcon.appiconset/icon.png
func hex(_ h: UInt32) -> Color { Color(red: Double((h >> 16) & 0xFF) / 255, green: Double((h >> 8) & 0xFF) / 255, blue: Double(h & 0xFF) / 255) }

func star(_ c: CGPoint, _ r: CGFloat) -> Path {
    var p = Path()
    for k in 0..<2 {
        var sq = Path()
        for i in 0..<4 {
            let a = Double(k) * .pi / 4 + Double(i) * .pi / 2 + .pi / 4
            let pt = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
            if i == 0 { sq.move(to: pt) } else { sq.addLine(to: pt) }
        }
        sq.closeSubpath(); p.addPath(sq)
    }
    return p
}

struct Icon: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [hex(0x22C1B8), hex(0x0B6F72)], startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                var y: CGFloat = 0, row = 0
                while y < size.height + 100 {
                    var x: CGFloat = row % 2 == 0 ? 0 : 64
                    while x < size.width + 100 { ctx.fill(star(CGPoint(x: x, y: y), 36), with: .color(.white.opacity(0.08))); x += 128 }
                    y += 74; row += 1
                }
                ctx.fill(Path(ellipseIn: CGRect(x: 170, y: 150, width: 690, height: 690)), with: .radialGradient(Gradient(colors: [hex(0xFFE9A0).opacity(0.55), .clear]), center: CGPoint(x: 515, y: 470), startRadius: 10, endRadius: 360))
            }
            // things spilling out of the basket
            ZStack {
                Text("🧸").font(.system(size: 250)).rotationEffect(.degrees(-18)).offset(x: -170, y: -120)
                Text("⚽").font(.system(size: 210)).rotationEffect(.degrees(10)).offset(x: 175, y: -150)
                Text("🎮").font(.system(size: 220)).rotationEffect(.degrees(-6)).offset(x: 10, y: -250)
                Text("🍩").font(.system(size: 170)).rotationEffect(.degrees(20)).offset(x: 230, y: 30)
                Text("👟").font(.system(size: 190)).rotationEffect(.degrees(-25)).offset(x: -250, y: 30)
            }
            .shadow(color: .black.opacity(0.25), radius: 10, y: 10)
            Canvas { ctx, size in
                let w: CGFloat = 640, h: CGFloat = 380
                let ox = (size.width - w) / 2, oy: CGFloat = 520
                var body = Path()
                body.move(to: CGPoint(x: ox, y: oy)); body.addLine(to: CGPoint(x: ox + w, y: oy))
                body.addLine(to: CGPoint(x: ox + w - 60, y: oy + h)); body.addQuadCurve(to: CGPoint(x: ox + 60, y: oy + h), control: CGPoint(x: ox + w / 2, y: oy + h + 30))
                body.closeSubpath()
                ctx.fill(body, with: .color(hex(0xE0A65A)))
                var g = ctx; g.clip(to: body)
                var y = oy + 20, row = 0
                while y < oy + h {
                    var x = ox + (row % 2 == 0 ? 0 : 30)
                    while x < ox + w { g.fill(Path(roundedRect: CGRect(x: x, y: y, width: 44, height: 22), cornerRadius: 8), with: .color(hex(0xC4843A))); x += 60 }
                    y += 34; row += 1
                }
                let band = oy + 150
                g.fill(Path(CGRect(x: ox, y: band, width: w, height: 70)), with: .color(hex(0xB8322F)))
                var x = ox, flip = false
                while x < ox + w {
                    var t = Path()
                    if flip { t.move(to: CGPoint(x: x, y: band + 10)); t.addLine(to: CGPoint(x: x + 52, y: band + 10)); t.addLine(to: CGPoint(x: x + 26, y: band + 60)) }
                    else { t.move(to: CGPoint(x: x, y: band + 60)); t.addLine(to: CGPoint(x: x + 52, y: band + 60)); t.addLine(to: CGPoint(x: x + 26, y: band + 10)) }
                    t.closeSubpath(); g.fill(t, with: .color(flip ? .white : hex(0x1F1A17)))
                    x += 52; flip.toggle()
                }
                ctx.stroke(body, with: .color(hex(0x1D2B5C)), lineWidth: 18)
                let rim = Path(roundedRect: CGRect(x: ox - 20, y: oy - 30, width: w + 40, height: 66), cornerRadius: 33)
                ctx.fill(rim, with: .color(hex(0xC4843A)))
                ctx.stroke(rim, with: .color(hex(0x1D2B5C)), lineWidth: 18)
            }
        }
        .frame(width: 1024, height: 1024)
    }
}

@main struct MakeIcon {
    @MainActor static func main() {
        let r = ImageRenderer(content: Icon())
        r.scale = 1
        guard let cg = r.cgImage else { return }
        // opaque, no alpha (App Store requirement)
        let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    }
}
