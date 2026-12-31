// Tiles screenshots into one labelled contact sheet (JPEG).
//   swift tools/sheet.swift out.jpg columns a.png b.png ...
import AppKit

let args = CommandLine.arguments
let out = args[1], cols = Int(args[2])!
let files = Array(args.dropFirst(3))
let images = files.compactMap { NSImage(contentsOfFile: $0) }
let w: CGFloat = 430, h: CGFloat = 934, pad: CGFloat = 16, label: CGFloat = 34
let rows = (images.count + cols - 1) / cols
let size = NSSize(width: CGFloat(cols) * (w + pad) + pad, height: CGFloat(rows) * (h + pad + label) + pad)
let sheet = NSImage(size: size)
sheet.lockFocus()
NSColor(calibratedRed: 0.96, green: 0.93, blue: 0.88, alpha: 1).setFill()
NSRect(origin: .zero, size: size).fill()
for (i, img) in images.enumerated() {
    let c = i % cols, r = i / cols
    let x = pad + CGFloat(c) * (w + pad)
    let y = size.height - (CGFloat(r) + 1) * (h + pad + label)
    img.draw(in: NSRect(x: x, y: y, width: w, height: h))
    let name = (files[i] as NSString).lastPathComponent.replacingOccurrences(of: ".png", with: "").replacingOccurrences(of: "level", with: "Level ")
    (name as NSString).draw(at: NSPoint(x: x + 4, y: y + h + 6), withAttributes: [.font: NSFont.boldSystemFont(ofSize: 22), .foregroundColor: NSColor.darkGray])
}
sheet.unlockFocus()
let rep = NSBitmapImageRep(data: sheet.tiffRepresentation!)!
try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.82])!.write(to: URL(fileURLWithPath: out))
