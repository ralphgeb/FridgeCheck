import UIKit

/// One drawn item: its picture, where its base point is, and which pixels are solid (for exact taps).
struct ItemArt {
    let id: String
    let cat: String
    let size: CGSize            // in points, before the room's zoom
    let anchor: CGPoint         // the item's resting point inside the picture
    let thickness: CGFloat      // for flat soft things: how high a pile on it starts (cm), else 0
    let image: UIImage
    private let mask: [UInt8]
    private let mw: Int, mh: Int

    init(id: String, cat: String, size: CGSize, anchor: CGPoint, thickness: CGFloat, image: UIImage) {
        self.id = id; self.cat = cat; self.size = size; self.anchor = anchor; self.thickness = thickness; self.image = image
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
    func solid(at q0: CGPoint, slack: CGFloat = 0, flip: Bool = false, tilt: Double = 0) -> Bool {
        var q = q0
        if tilt != 0 {
            // undo the turn (it turns about the resting point, after mirroring)
            let cx = flip ? size.width - anchor.x : anchor.x, cy = anchor.y
            let a = -tilt * .pi / 180, dx = q.x - cx, dy = q.y - cy
            q = CGPoint(x: cx + dx * cos(a) - dy * sin(a), y: cy + dx * sin(a) + dy * cos(a))
        }
        let p = flip ? CGPoint(x: size.width - q.x, y: q.y) : q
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

/// A place things get left: a strip (or a few rows) on a surface, lined up with one wall.
struct Surface: Decodable {
    let name: String
    let x0, x1, y0, y1, z, w: CGFloat
    let axis: String            // "x" or "y": the direction things line up in
    let rows: Int
    let maxW, maxH: CGFloat     // inside a cubby: the biggest thing that fits (picture cm), 0 for no limit
    let small: Bool             // only small things (sofa arms, stools)

    enum CodingKeys: String, CodingKey { case name, x0, x1, y0, y1, z, w, axis, rows, maxW, maxH, small }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        x0 = try c.decode(CGFloat.self, forKey: .x0); x1 = try c.decode(CGFloat.self, forKey: .x1)
        y0 = try c.decode(CGFloat.self, forKey: .y0); y1 = try c.decode(CGFloat.self, forKey: .y1)
        z = try c.decode(CGFloat.self, forKey: .z); w = try c.decode(CGFloat.self, forKey: .w)
        axis = try c.decodeIfPresent(String.self, forKey: .axis) ?? "x"
        rows = try c.decodeIfPresent(Int.self, forKey: .rows) ?? 1
        maxW = try c.decodeIfPresent(CGFloat.self, forKey: .maxW) ?? 0
        maxH = try c.decodeIfPresent(CGFloat.self, forKey: .maxH) ?? 0
        small = try c.decodeIfPresent(Bool.self, forKey: .small) ?? false
    }
}

/// Solid furniture (world box): nothing may be left behind or under it, where the flat room picture would show it on top.
/// Furniture as a box; `bottom` > 0 for things held up in the air (an umbrella's canopy, a wall shelf).
struct Block: Decodable {
    let x0, x1, y0, y1, top: CGFloat
    var bottom: CGFloat = 0
    enum CodingKeys: String, CodingKey { case x0, x1, y0, y1, top, bottom }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        x0 = try c.decode(CGFloat.self, forKey: .x0); x1 = try c.decode(CGFloat.self, forKey: .x1)
        y0 = try c.decode(CGFloat.self, forKey: .y0); y1 = try c.decode(CGFloat.self, forKey: .y1)
        top = try c.decode(CGFloat.self, forKey: .top); bottom = try c.decodeIfPresent(CGFloat.self, forKey: .bottom) ?? 0
    }
}

/// A room picture and the flat surfaces in it that things can rest on.
struct RoomArtInfo: Decodable {
    let w, h, zoom, vx, vy: CGFloat
    var itemScale: CGFloat = 1.6        // items show this much larger than life
    let surfaces: [Surface]
    var blocks: [Block] = []

    enum CodingKeys: String, CodingKey { case w, h, zoom, vx, vy, itemScale, surfaces, blocks }
    init(w: CGFloat, h: CGFloat, zoom: CGFloat, vx: CGFloat, vy: CGFloat, surfaces: [Surface]) {
        self.w = w; self.h = h; self.zoom = zoom; self.vx = vx; self.vy = vy; self.surfaces = surfaces
    }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        w = try c.decode(CGFloat.self, forKey: .w); h = try c.decode(CGFloat.self, forKey: .h)
        zoom = try c.decode(CGFloat.self, forKey: .zoom)
        vx = try c.decode(CGFloat.self, forKey: .vx); vy = try c.decode(CGFloat.self, forKey: .vy)
        itemScale = try c.decodeIfPresent(CGFloat.self, forKey: .itemScale) ?? 1.6
        surfaces = try c.decode([Surface].self, forKey: .surfaces)
        blocks = try c.decodeIfPresent([Block].self, forKey: .blocks) ?? []
    }

    /// Where a world point (room units) lands on the picture, in picture points.
    func picture(x: CGFloat, y: CGFloat, z: CGFloat) -> CGPoint {
        let c: CGFloat = 0.8660254
        return CGPoint(x: ((x - y) * c - vx) * zoom, y: ((x + y) * 0.5 - z - vy) * zoom)
    }
}

@MainActor
final class ArtStore {
    static let shared = ArtStore()

    private struct Entry: Decodable { let cat: String; let w, h, ax, ay: CGFloat; let th: CGFloat? }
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
        let e = entries[id] ?? Entry(cat: "?", w: 10, h: 10, ax: 5, ay: 10, th: 0)
        let img = UIImage(named: "i_\(id).png") ?? UIImage()
        let a = ItemArt(id: id, cat: e.cat, size: CGSize(width: e.w, height: e.h), anchor: CGPoint(x: e.ax, y: e.ay), thickness: e.th ?? 0, image: img)
        cache[id] = a
        return a
    }

    func room(_ id: String) -> (UIImage, RoomArtInfo) {
        if let r = rooms[id] { return r }
        let img = UIImage(named: "room_\(id).jpg") ?? UIImage()
        var info = RoomArtInfo(w: 760, h: 852, zoom: 2.0, vx: -190, vy: -110, surfaces: [])
        if let url = Bundle.main.url(forResource: "room_\(id)", withExtension: "json"),
           let data = try? Data(contentsOf: url), let i = try? JSONDecoder().decode(RoomArtInfo.self, from: data) { info = i }
        rooms[id] = (img, info)
        return (img, info)
    }

    func preload(_ ids: [String]) { for id in ids { _ = item(id) } }
}

/// Arabic names for each kind of thing.
enum Names {
    static var category: [String: String] { Lang.english ? categoryEn : categoryAr }
    static let categoryEn: [String: String] = [
        "clock": "Clocks", "mug": "Mugs", "book": "Books", "electronics": "Gadgets", "games": "Video games", "towel": "Towels",
        "clothes": "Clothes", "tees": "Clothes", "slippers": "Slippers", "packs": "Bags", "playthings": "Toys", "drinks": "Drinks",
        "blanket": "Blankets", "cushion": "Cushions", "fruit": "Fruit", "plant": "Plants", "candle": "Candles",
        "coffee": "Coffee & tea", "snack": "Snacks", "shoes": "Shoes", "cap": "Caps", "glasses": "Glasses",
        "perfume": "Perfume", "ball": "Sports", "toy": "Teddies", "makeup": "Makeup", "bag": "Bags",
        "hair": "Hair things", "scarf": "Scarves",
        "bottle": "Bottles", "beach": "Beach things", "food": "Food", "cleaning": "Cleaning", "icecream": "Ice cream",
        "soap": "Soaps", "pencil": "Pencils", "socks": "Socks", "appliance": "Kitchen things", "pastry": "Pastries", "bowl": "Bowls",
        "pjgirl": "Pyjamas", "pjboy": "Pyjamas", "pants": "Trousers", "hoodie": "Hoodies", "remote": "Remotes", "utensil": "Utensils", "juice": "Juices",
    ]
    static let categoryAr: [String: String] = [
        "clock": "ساعات", "mug": "أكواب", "book": "كتب", "electronics": "أجهزة", "games": "ألعاب فيديو", "towel": "مناشف", "clothes": "ملابس", "tees": "ملابس", "slippers": "شباشب", "packs": "شنط", "playthings": "ألعاب", "drinks": "مشروبات",
        "blanket": "بطانيات", "cushion": "مخدات", "fruit": "فواكه", "plant": "نباتات", "candle": "شموع",
        "coffee": "قهوة وشاي", "snack": "سناكات", "shoes": "أحذية", "cap": "كابات", "glasses": "نظارات",
        "perfume": "عطور وبخور", "ball": "رياضة", "toy": "دباديب", "makeup": "مكياج", "bag": "شنط",
        "hair": "إكسسوار شعر", "scarf": "شمغ وشيل",
        "bottle": "قوارير", "beach": "أغراض البحر", "food": "أكل", "cleaning": "منظفات", "icecream": "آيسكريم",
        "soap": "صابون", "pencil": "أقلام", "socks": "جوارب", "appliance": "أدوات المطبخ", "pastry": "مخبوزات", "bowl": "صحون",
        "pjgirl": "بيجامات", "pjboy": "بيجامات", "pants": "بناطيل", "hoodie": "هوديات", "remote": "ريموتات", "utensil": "أدوات طبخ", "juice": "عصائر",
    ]
    static func of(_ cat: String) -> String { category[cat] ?? cat }
}
