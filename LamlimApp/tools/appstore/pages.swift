// App Store pages for Lamlim: a big headline over a phone showing the real game, with painted things around it.
//   swiftc -O -o /tmp/pages tools/appstore/pages.swift && /tmp/pages <shots dir> <out dir> [ar en]
// Writes <out>/<lang>/01.png … 06.png at 1320 x 2868 (the 6.9" iPhone size App Store Connect asks for).
// The shots are simulator screenshots named like tools/shots.sh makes them (hero.png, level3.png, … and *_en.png).
import AppKit
import CoreText

// --ipad: landscape pages, 2752 x 2064 (the 13" iPad size), from iPad screenshots
let ipad = CommandLine.arguments.contains("--ipad")
let W: CGFloat = ipad ? 2752 : 1320, H: CGFloat = ipad ? 2064 : 2868
let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let app = here.deletingLastPathComponent().deletingLastPathComponent()
for f in ["Lalezar-Regular.ttf", "BalooBhaijaan2.ttf"] {
    CTFontManagerRegisterFontsForURL(app.appendingPathComponent("Sources/Fonts/\(f)") as CFURL, .process, nil)
}

struct Page { let shot: String; let ar: (String, String); let en: (String, String); let top: UInt32; let bottom: UInt32; let deco: [String] }
let pages: [Page] = [
    Page(shot: "hero", ar: ("لملم الفوضى!", "رتّب الغرفة واملأ السلال"), en: ("Tidy up the mess!", "Sort every room, fill every box"),
         top: 0xFFE3B0, bottom: 0xF6C27A, deco: ["i_mugs_cat", "i_socks_argyle", "i_candles_jar"]),
    Page(shot: "level3", ar: ("غرف مليانة أغراض", "دوّر تحت الكوم وطلّع كل شي"), en: ("Rooms packed with stuff", "Dig through the heaps"),
         top: 0xF9D2C4, bottom: 0xE9A48E, deco: ["i_pastries_croissant", "i_bowls_blue"]),
    Page(shot: "play", ar: ("اضغط ويطير للسلة", "كل غرض له سلته"), en: ("Tap it, it flies home", "Every thing has its box"),
         top: 0xD5ECD9, bottom: 0x9ED2AE, deco: ["i_juices_orange", "i_remotes_tv"]),
    Page(shot: "level8", ar: ("من الديوانية للبحر", "عشر غرف مرسومة باليد"), en: ("From the diwaniya to the beach", "Ten hand-painted rooms"),
         top: 0xCFE8F6, bottom: 0x8CC7E6, deco: ["i_hoodies_yellow", "i_pjboy_space"]),
    Page(shot: "level10", ar: ("لمسة عربية", "حوش ونافورة ودلّة وصينية"), en: ("An Arabic touch", "Courtyards, majlis and a dallah"),
         top: 0xF6E2B8, bottom: 0xE2B872, deco: ["i_utensils_spoon", "i_mugs_cat"]),
    Page(shot: "level6", ar: ("مراحل بلا نهاية", "كل مرحلة في غرفة جديدة"), en: ("Level after level", "Every level, a new room"),
         top: 0xE8DDF7, bottom: 0xC5B2EC, deco: ["i_pjgirl_unicorn", "i_socks_argyle"]),
]

func color(_ h: UInt32) -> CGColor { CGColor(red: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1) }

/// One line of text, centred at (cx, y-baseline), shaped by CoreText (Arabic joins and runs right to left).
func text(_ ctx: CGContext, _ s: String, font: String, size: CGFloat, color c: CGColor, cx: CGFloat, y: CGFloat, maxW: CGFloat, stroke: CGColor? = nil) {
    var size = size
    var line: CTLine
    repeat {
        var f = CTFontCreateWithName(font as CFString, size, nil)
        if font.hasPrefix("Baloo") {   // the variable font at an extra-bold weight
            let d = CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute: "Baloo Bhaijaan 2",
                kCTFontVariationAttribute: [0x77676874: 800]] as CFDictionary)
            f = CTFontCreateWithFontDescriptor(d, size, nil)
        }
        var attrs: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: c]
        if let stroke { attrs[.strokeColor] = stroke; attrs[.strokeWidth] = -9 }
        line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
        if CTLineGetTypographicBounds(line, nil, nil, nil) <= maxW { break }
        size -= 4
    } while size > 30
    let w = CTLineGetTypographicBounds(line, nil, nil, nil)
    ctx.textPosition = CGPoint(x: cx - w / 2, y: y)
    CTLineDraw(line, ctx)
}

func image(_ path: String) -> CGImage? {
    guard let i = NSImage(contentsOfFile: path) else { return nil }
    var r = CGRect(origin: .zero, size: i.size)
    return i.cgImage(forProposedRect: &r, context: nil, hints: nil)
}

let args = CommandLine.arguments.filter { $0 != "--ipad" }
guard args.count >= 3 else { print("pages <shots dir> <out dir> [langs]"); exit(1) }
let shots = args[1], out = args[2]
let langs = args.count > 3 ? Array(args[3...]) : ["ar", "en"]
let art = app.appendingPathComponent("Sources/ArtOut").path

for lang in langs {
    let dir = "\(out)/\(lang)"
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    for (n, p) in pages.enumerated() {
        let name = lang == "en" ? "\(p.shot)_en" : p.shot
        guard let shot = image("\(shots)/\(name).png") else { print("missing \(name).png"); continue }
        let ctx = CGContext(data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        // background: a warm gradient with soft sun rays
        let g = CGGradient(colorsSpace: nil, colors: [color(p.top), color(p.bottom)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: 0), options: [])
        ctx.saveGState()
        ctx.translateBy(x: W / 2, y: H - (ipad ? 420 : 520))
        for i in 0..<14 {
            ctx.rotate(by: .pi / 7)
            ctx.move(to: .zero); ctx.addLine(to: CGPoint(x: -120, y: 2400)); ctx.addLine(to: CGPoint(x: 120, y: 2400)); ctx.closePath()
            ctx.setFillColor(CGColor(gray: 1, alpha: i % 2 == 0 ? 0.13 : 0.06)); ctx.fillPath()
        }
        ctx.restoreGState()
        // headline and line under it
        let (t1, t2) = lang == "en" ? p.en : p.ar
        let ink = color(0x3B2314)
        text(ctx, t1, font: "Lalezar", size: lang == "en" ? 128 : 150, color: color(0xFFFFFF), cx: W / 2, y: H - (ipad ? 200 : 300), maxW: W - 120, stroke: ink)
        text(ctx, t2, font: "Baloo", size: 72, color: ink, cx: W / 2, y: H - (ipad ? 310 : 420), maxW: W - 140)
        // the phone: the screenshot with rounded corners, a dark bezel and a soft shadow
        let sw: CGFloat = ipad ? 2000 : 1010, sh = sw * CGFloat(shot.height) / CGFloat(shot.width)
        let frame = CGRect(x: (W - sw) / 2, y: H - (ipad ? 400 : 520) - sh - 20, width: sw, height: sh)
        let bezel = frame.insetBy(dx: ipad ? -34 : -26, dy: ipad ? -34 : -26)
        let (rb, rs): (CGFloat, CGFloat) = ipad ? (80, 50) : (150, 126)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -30), blur: 80, color: CGColor(gray: 0, alpha: 0.35))
        ctx.addPath(CGPath(roundedRect: bezel, cornerWidth: rb, cornerHeight: rb, transform: nil))
        ctx.setFillColor(color(0x1C1C1E)); ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: frame, cornerWidth: rs, cornerHeight: rs, transform: nil)); ctx.clip()
        ctx.draw(shot, in: frame)
        ctx.restoreGState()
        // painted things peeking from the sides
        for (i, d) in p.deco.enumerated() {
            guard let im = image("\(art)/\(d).png") else { continue }
            let s: CGFloat = 300 / CGFloat(max(im.width, im.height))
            let w = CGFloat(im.width) * s, h = CGFloat(im.height) * s
            let left = i % 2 == 0
            let r = ipad ? CGRect(x: left ? 30 : W - w - 30, y: H - 900 - CGFloat(i) * 700, width: w, height: h)
                         : CGRect(x: left ? 10 : W - w - 10, y: H - 760 - CGFloat(i) * 820, width: w, height: h)
            ctx.saveGState()
            ctx.translateBy(x: r.midX, y: r.midY); ctx.rotate(by: left ? 0.2 : -0.2); ctx.translateBy(x: -r.midX, y: -r.midY)
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: CGColor(gray: 0, alpha: 0.3))
            ctx.draw(im, in: r)
            ctx.restoreGState()
        }
        let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
        // App Store Connect refuses pictures with transparency: save without alpha
        let flat = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 3,
                                    hasAlpha: false, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: flat)
        rep.draw(in: NSRect(x: 0, y: 0, width: W, height: H))
        NSGraphicsContext.restoreGraphicsState()
        try! flat.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: String(format: "%@/%02d.png", dir, n + 1)))
        print("\(lang) \(n + 1)")
    }
}
