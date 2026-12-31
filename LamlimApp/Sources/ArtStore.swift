import UIKit

/// One drawn item: its picture, where its base point is, and which pixels are solid (for exact taps).
struct ItemArt {
    let id: String
    let cat: String
    let size: CGSize            // in points, before the room's zoom
    let anchor: CGPoint         // the item's resting point inside the picture
    let image: UIImage
    private let mask: [UInt8]
    private let mw: Int, mh: Int

    init(id: String, cat: String, size: CGSize, anchor: CGPoint, image: UIImage) {
        self.id = id; self.cat = cat; self.size = size; self.anchor = anchor; self.image = image
        mw = max(1, Int(size.width.rounded(.up)) * 2)
        mh = max(1, Int(size.height.rounded(.up)) * 2)
        var m = [UInt8](repeating: 0, count: mw * mh)
        if let cg = image.cgImage,
           let ctx = CGContext(data: &m, width: mw, height: mh, bitsPerComponent: 8, bytesPerRow: mw, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) {
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: mw, height: mh))
        }
        mask = m
    }

    /// Is the picture solid at this point (in points from its top-left)? `slack` widens the test a little for fingers.
    func solid(at p: CGPoint, slack: CGFloat = 0) -> Bool {
        let sx = CGFloat(mw) / size.width, sy = CGFloat(mh) / size.height
        let steps: [CGFloat] = slack > 0 ? [0, -slack, slack] : [0]
        for dx in steps {
            for dy in steps {
                let x = Int((p.x + dx) * sx), y = Int((p.y + dy) * sy)
                guard x >= 0, y >= 0, x < mw, y < mh else { continue }
                // the context draws with the origin at the bottom-left, so rows are flipped
                if mask[(mh - 1 - y) * mw + x] > 110 { return true }
            }
        }
        return false
    }
}

struct Surface: Decodable {
    let name: String
    let x0, x1, y0, y1, z, w: CGFloat
}

/// A room picture and the flat surfaces in it that things can rest on.
struct RoomArtInfo: Decodable {
    let w, h, zoom, vx, vy: CGFloat
    let surfaces: [Surface]

    /// Where a world point (room units) lands on the picture, in picture points.
    func picture(x: CGFloat, y: CGFloat, z: CGFloat) -> CGPoint {
        let c: CGFloat = 0.8660254
        return CGPoint(x: ((x - y) * c - vx) * zoom, y: ((x + y) * 0.5 - z - vy) * zoom)
    }
}

@MainActor
final class ArtStore {
    static let shared = ArtStore()

    private struct Entry: Decodable { let cat: String; let w, h, ax, ay: CGFloat }
    private let entries: [String: Entry]
    let variants: [String: [String]]          // category → item ids
    private var cache: [String: ItemArt] = [:]
    private var rooms: [String: (UIImage, RoomArtInfo)] = [:]

    init() {
        if let url = Bundle.main.url(forResource: "items", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let e = try? JSONDecoder().decode([String: Entry].self, from: data) {
            entries = e
        } else {
            entries = [:]
        }
        var v: [String: [String]] = [:]
        for (id, e) in entries { v[e.cat, default: []].append(id) }
        variants = v.mapValues { $0.sorted() }
    }

    func item(_ id: String) -> ItemArt {
        if let a = cache[id] { return a }
        let e = entries[id] ?? Entry(cat: "?", w: 10, h: 10, ax: 5, ay: 10)
        let img = UIImage(named: "i_\(id).png") ?? UIImage()
        let a = ItemArt(id: id, cat: e.cat, size: CGSize(width: e.w, height: e.h), anchor: CGPoint(x: e.ax, y: e.ay), image: img)
        cache[id] = a
        return a
    }

    func room(_ id: String) -> (UIImage, RoomArtInfo) {
        if let r = rooms[id] { return r }
        let img = UIImage(named: "room_\(id).jpg") ?? UIImage()
        var info = RoomArtInfo(w: 800, h: 852, zoom: 2.2, vx: -181.8, vy: -136.4, surfaces: [])
        if let url = Bundle.main.url(forResource: "room_\(id)", withExtension: "json"),
           let data = try? Data(contentsOf: url), let i = try? JSONDecoder().decode(RoomArtInfo.self, from: data) { info = i }
        rooms[id] = (img, info)
        return (img, info)
    }

    func preload(_ ids: [String]) { for id in ids { _ = item(id) } }
}

/// Arabic names for each kind of thing.
enum Names {
    static let category: [String: String] = [
        "clock": "ساعات", "mug": "أكواب", "phone": "جوالات", "glasses": "نظارات",
        "ball": "كور", "controller": "يد تحكم", "perfume": "عطور", "cap": "كابات",
        "lipstick": "روج", "nail": "مناكير", "teddy": "دباديب", "bag": "شنط", "candle": "شموع", "hair": "إكسسوار شعر", "sheila": "شيل",
        "shirt": "تيشيرتات", "shemagh": "شمغ", "sneaker": "جزم", "book": "كتب", "snack": "سناكات",
    ]
    static func of(_ cat: String) -> String { category[cat] ?? cat }
}
