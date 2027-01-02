import Foundation

// Puts Lamlim's app icon in place: art/icon.png, painted by art/icon.py (the game's teal Sadu basket
// overflowing with its painted things, on warm sun rays). Kept as a Swift tool so every build script and workflow
// that runs it before building still works:
// swiftc -parse-as-library -o /tmp/lamlim-icon tools/make_icon.swift && /tmp/lamlim-icon Sources/Assets.xcassets/AppIcon.appiconset/icon.png
@main struct MakeIcon {
    static func main() throws {
        let src = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("art/icon.png")
        let dst = URL(fileURLWithPath: CommandLine.arguments[1])
        try? FileManager.default.removeItem(at: dst)
        try FileManager.default.copyItem(at: src, to: dst)
    }
}
