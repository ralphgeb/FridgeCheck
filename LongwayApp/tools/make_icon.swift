// Draws the Amble app icon: a white walking figure on a sunset gradient, with footsteps trailing behind.
// Run on a Mac before building (tools/shots.sh, tools/upload.sh and the GitHub workflows do it):
//   swiftc -parse-as-library -o /tmp/amble-icon tools/make_icon.swift && /tmp/amble-icon Sources/Assets.xcassets/AppIcon.appiconset/icon.png
import SwiftUI
import AppKit

struct Icon: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 1, green: 0.71, blue: 0.28), Color(red: 0.93, green: 0.36, blue: 0.18)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Path { p in
                p.move(to: CGPoint(x: 60, y: 990))
                p.addCurve(to: CGPoint(x: 400, y: 820), control1: CGPoint(x: 200, y: 990), control2: CGPoint(x: 300, y: 860))
            }
            .stroke(.white.opacity(0.35), style: StrokeStyle(lineWidth: 44, lineCap: .round, dash: [1, 90]))
            Image(systemName: "figure.walk")
                .font(.system(size: 500, weight: .bold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.12), radius: 20, y: 12)
                .position(x: 540, y: 500)
        }
        .frame(width: 1024, height: 1024)
    }
}

@main struct Main {
    @MainActor static func main() {
        let r = ImageRenderer(content: Icon())
        r.scale = 1
        // App Store icons must have no transparency: draw onto an opaque bitmap.
        guard let cg = r.cgImage,
              let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { print("couldn't draw the icon"); exit(1) }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
        print("icon drawn")
    }
}
