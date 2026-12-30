import SwiftUI
import AppKit

// Renders Pip in every mood to one PNG, for checking the drawing without building the app:
// swiftc -parse-as-library -o /tmp/pip Sources/Pip.swift tools/pip_preview.swift && /tmp/pip out.png
@main struct PipPreview {
    @MainActor static func main() {
        let view = HStack(spacing: 30) {
            ForEach([Pip.Mood.happy, .walking, .cheer, .sleepy], id: \.self) { m in
                VStack {
                    Pip(mood: m, still: true).frame(width: 220, height: 220)
                    Pip(mood: m, still: true).frame(width: 44, height: 44)
                }
            }
        }
        .padding(30)
        .background(Color(red: 0.98, green: 0.965, blue: 0.937))
        let r = ImageRenderer(content: view)
        r.scale = 2
        guard let img = r.cgImage else { return }
        let rep = NSBitmapImageRep(cgImage: img)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    }
}
