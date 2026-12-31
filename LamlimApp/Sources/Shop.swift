import SwiftUI
import StoreKit

/// The coin store: four packs of coins (consumable in-app purchases), plus a few free coins for watching an ad.
@MainActor
final class Shop: ObservableObject {
    static let shared = Shop()

    struct Pack: Identifiable {
        let id: String          // the App Store product id
        let name: String
        let coins: Int
        let fallbackPrice: String
        let tag: String?
    }
    static let packs: [Pack] = [
        Pack(id: "com.ralphgeb.halo.coins500", name: "حفنة عملات", coins: 500, fallbackPrice: "$0.99", tag: nil),
        Pack(id: "com.ralphgeb.halo.coins1200", name: "كيس عملات", coins: 1200, fallbackPrice: "$1.99", tag: "+٢٠٪"),
        Pack(id: "com.ralphgeb.halo.coins3500", name: "صندوق عملات", coins: 3500, fallbackPrice: "$4.99", tag: "الأكثر طلباً"),
        Pack(id: "com.ralphgeb.halo.coins8000", name: "كنز العملات", coins: 8000, fallbackPrice: "$9.99", tag: "أفضل قيمة"),
    ]
    static let adCoins = 50

    @Published var products: [String: Product] = [:]
    @Published var open = false
    @Published var busy: String?
    @Published var message: String?
    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await r in StoreKit.Transaction.updates { await self?.handle(r) }
        }
        Task { await load() }
    }

    func load() async {
        guard products.isEmpty else { return }
        if let ps = try? await Product.products(for: Self.packs.map(\.id)) {
            products = Dictionary(uniqueKeysWithValues: ps.map { ($0.id, $0) })
        }
    }

    func price(_ p: Pack) -> String { products[p.id]?.displayPrice ?? p.fallbackPrice }
    func available(_ p: Pack) -> Bool { products[p.id] != nil }

    func buy(_ p: Pack) async {
        guard let product = products[p.id] else {
            message = "المتجر غير متاح الحين، جرّب بعدين"
            Haptics.fail()
            return
        }
        busy = p.id
        defer { busy = nil }
        do {
            switch try await product.purchase() {
            case .success(let r): await handle(r)
            case .pending: message = "الشراء ينتظر الموافقة"
            default: break
            }
        } catch {
            message = "ما تم الشراء"
        }
    }

    private func handle(_ r: VerificationResult<StoreKit.Transaction>) async {
        guard case .verified(let t) = r else { return }
        if let p = Self.packs.first(where: { $0.id == t.productID }), t.revocationDate == nil {
            withAnimation { Progress.shared.coins += p.coins * max(1, t.purchasedQuantity) }
            Sound.shared.play(.coin)
            Haptics.success()
        }
        await t.finish()
    }

    func watchForCoins() {
        Ads.shared.rewarded {
            withAnimation { Progress.shared.coins += Self.adCoins }
            Sound.shared.play(.coin)
            Haptics.success()
        }
    }
}

/// The store sheet.
struct CoinStore: View {
    @ObservedObject var shop = Shop.shared
    @ObservedObject var progress = Progress.shared

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea().onTapGesture { close() }
            VStack(spacing: 12) {
                HStack {
                    CoinPill(coins: progress.coins)
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark").font(.system(size: 17, weight: .black)).foregroundStyle(.white)
                            .frame(width: 40, height: 40).background(Circle().fill(Theme.red)).overlay(Circle().strokeBorder(Theme.night, lineWidth: 2.5))
                    }.buttonStyle(.plain)
                }
                StrokeText(text: "متجر العملات", size: 40, fill: Theme.gold, stroke: Color(hex: 0x8A3A10), width: 4)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(Array(Shop.packs.enumerated()), id: \.1.id) { i, p in
                        PackCard(pack: p, size: i, price: shop.price(p), busy: shop.busy == p.id) { Task { await shop.buy(p) } }
                    }
                }
                Button { shop.watchForCoins() } label: {
                    HStack(spacing: 10) {
                        AdBadge(size: 30)
                        Text("شاهد إعلان").font(Theme.body(19, .heavy)).foregroundStyle(.white)
                        Spacer()
                        Text("+\(ar(Shop.adCoins))").font(Theme.body(20, .heavy)).foregroundStyle(.white)
                        CoinIcon().frame(width: 26, height: 26)
                    }
                    .padding(.horizontal, 14).frame(height: 54)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: 0x2F7BEA)))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.night, lineWidth: 2.5))
                }.buttonStyle(.plain)
                if let m = shop.message {
                    Text(m).font(Theme.body(15, .heavy)).foregroundStyle(.white)
                        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { shop.message = nil } }
                }
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(LinearGradient(colors: [Color(hex: 0x2B5FB8), Color(hex: 0x1B3E86)], startPoint: .top, endPoint: .bottom)))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Theme.night, lineWidth: 3))
            .overlay(StarPatternOverlay().clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous)).allowsHitTesting(false))
            .padding(.horizontal, 14)
        }
        .task { await shop.load() }
    }

    private func close() { withAnimation(.spring(response: 0.3)) { shop.open = false } }
}

/// A faint eight-pointed star lattice, for an Arabic feel on the store panel.
struct StarPatternOverlay: View {
    var body: some View {
        Canvas { c, size in
            let s: CGFloat = 46
            var y: CGFloat = 0
            while y < size.height + s {
                var x: CGFloat = (Int(y / s) % 2 == 0) ? 0 : s / 2
                while x < size.width + s {
                    c.stroke(StarPattern.star(center: CGPoint(x: x, y: y), r: 13), with: .color(.white.opacity(0.07)), lineWidth: 1.5)
                    x += s
                }
                y += s * 0.9
            }
        }
    }
}

struct PackCard: View {
    let pack: Shop.Pack
    let size: Int
    let price: String
    let busy: Bool
    let buy: () -> Void

    var body: some View {
        Button(action: buy) {
            VStack(spacing: 4) {
                ZStack(alignment: .top) {
                    CoinHeap(size: size).frame(height: 78).padding(.top, 14)
                    if let t = pack.tag {
                        Text(t).font(Theme.body(12, .heavy)).foregroundStyle(.white)
                            .padding(.horizontal, 8).padding(.vertical, 1)
                            .background(Capsule().fill(Theme.red)).overlay(Capsule().strokeBorder(Theme.night, lineWidth: 1.5))
                    }
                }
                HStack(spacing: 4) {
                    Text(ar(pack.coins)).font(Theme.display(24)).foregroundStyle(Theme.goldDeep)
                    CoinIcon().frame(width: 20, height: 20)
                }
                .environment(\.layoutDirection, .leftToRight)
                Text(pack.name).font(Theme.body(14, .heavy)).foregroundStyle(Theme.ink)
                ZStack {
                    if busy { ProgressView().tint(.white) } else {
                        Text(price).font(Theme.body(18, .heavy)).foregroundStyle(.white)
                    }
                }
                .frame(maxWidth: .infinity).frame(height: 36)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.green))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.greenDeep, lineWidth: 2))
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(hex: 0xFFF7EC)))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.night, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
    }
}

/// Coins piled up: a few for the small pack, a chest for the biggest.
struct CoinHeap: View {
    let size: Int
    var body: some View {
        GeometryReader { g in
            let c = min(g.size.width, g.size.height)
            let coin = c * 0.36
            ZStack {
                if size >= 3 {
                    // a chest with coins spilling over
                    RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x8A4B22))
                        .frame(width: c * 1.0, height: c * 0.5).offset(y: c * 0.2)
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.night, lineWidth: 2).frame(width: c * 1.0, height: c * 0.5).offset(y: c * 0.2))
                    Rectangle().fill(Theme.gold).frame(width: c * 1.0, height: 5).offset(y: c * 0.1)
                    Rectangle().fill(Theme.gold).frame(width: 9, height: c * 0.5).offset(y: c * 0.2)
                }
                ForEach(Array(spots.enumerated()), id: \.0) { _, p in
                    CoinIcon().frame(width: coin, height: coin).offset(x: p.x * c, y: p.y * c)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
    }
    private var spots: [CGPoint] {
        switch size {
        case 0: return [CGPoint(x: -0.12, y: 0.12), CGPoint(x: 0.14, y: 0.1), CGPoint(x: 0, y: -0.08)]
        case 1: return [CGPoint(x: -0.3, y: 0.16), CGPoint(x: 0, y: 0.18), CGPoint(x: 0.3, y: 0.16), CGPoint(x: -0.15, y: -0.02), CGPoint(x: 0.15, y: -0.02), CGPoint(x: 0, y: -0.2)]
        case 2: return [CGPoint(x: -0.45, y: 0.18), CGPoint(x: -0.15, y: 0.2), CGPoint(x: 0.15, y: 0.2), CGPoint(x: 0.45, y: 0.18),
                        CGPoint(x: -0.3, y: 0.0), CGPoint(x: 0, y: 0.0), CGPoint(x: 0.3, y: 0.0), CGPoint(x: -0.15, y: -0.18), CGPoint(x: 0.15, y: -0.18), CGPoint(x: 0, y: -0.34)]
        default: return [CGPoint(x: -0.32, y: -0.06), CGPoint(x: -0.1, y: -0.12), CGPoint(x: 0.12, y: -0.1), CGPoint(x: 0.34, y: -0.05),
                         CGPoint(x: -0.2, y: -0.26), CGPoint(x: 0.02, y: -0.3), CGPoint(x: 0.24, y: -0.24), CGPoint(x: -0.05, y: -0.44)]
        }
    }
}
