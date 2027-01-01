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
        Pack(id: "com.ralphgeb.halo.coins500", name: t("حفنة عملات", "Handful of coins"), coins: 500, fallbackPrice: "$0.99", tag: nil),
        Pack(id: "com.ralphgeb.halo.coins1200", name: t("كيس عملات", "Bag of coins"), coins: 1200, fallbackPrice: "$1.99", tag: t("+٢٠٪", "+20%")),
        Pack(id: "com.ralphgeb.halo.coins3500", name: t("صندوق عملات", "Chest of coins"), coins: 3500, fallbackPrice: "$4.99", tag: t("الأكثر طلباً", "Most popular")),
        Pack(id: "com.ralphgeb.halo.coins8000", name: t("كنز العملات", "Coin treasure"), coins: 8000, fallbackPrice: "$9.99", tag: t("أفضل قيمة", "Best value")),
    ]
    static let adCoins = 50

    @Published var products: [String: Product] = [:]
    @Published var open = false { didSet { if open && !oldValue { Analytics.shared.log("store_open") } } }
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
            message = t("المتجر غير متاح الحين، جرّب بعدين", "The store isn't available right now, try later")
            Haptics.fail()
            return
        }
        busy = p.id
        defer { busy = nil }
        do {
            switch try await product.purchase() {
            case .success(let r): await handle(r)
            case .pending: message = t("الشراء ينتظر الموافقة", "The purchase is waiting for approval")
            default: break
            }
        } catch {
            message = t("ما تم الشراء", "Purchase didn't go through")
        }
    }

    private func handle(_ r: VerificationResult<StoreKit.Transaction>) async {
        guard case .verified(let t) = r else { return }
        if let p = Self.packs.first(where: { $0.id == t.productID }), t.revocationDate == nil {
            withAnimation { Progress.shared.coins += p.coins * max(1, t.purchasedQuantity) }
            let price = products[t.productID].map { NSDecimalNumber(decimal: $0.price).doubleValue } ?? 0
            Analytics.shared.log("purchase", num: price, str: t.productID)
            Sound.shared.play(.coin)
            Haptics.success()
        }
        await t.finish()
    }

    func watchForCoins() {
        Ads.shared.rewarded("coins") {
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
            Color.black.opacity(0.6).ignoresSafeArea().onTapGesture { close() }
            VStack(spacing: 0) {
                Ribbon(text: t("متجر العملات", "Coin Store"), fill: [Color(hex: 0xFFD34D), Color(hex: 0xE89A12)]).zIndex(2).padding(.bottom, -16)
                VStack(spacing: 12) {
                    HStack {
                        Button(action: close) { RoundGlossy(icon: "xmark", size: 40) }.buttonStyle(.plain)
                        Spacer()
                        CoinPill(coins: progress.coins)
                    }
                    .padding(.top, 14)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 12) {
                        ForEach(Array(Shop.packs.enumerated()), id: \.1.id) { i, p in
                            PackCard(pack: p, size: i, price: shop.price(p), busy: shop.busy == p.id) { Task { await shop.buy(p) } }
                        }
                    }
                    Button { shop.watchForCoins() } label: {
                        HStack(spacing: 10) {
                            AdBadge(size: 34)
                            VStack(alignment: .leading, spacing: -3) {
                                Text(t("عملات مجانية", "Free coins")).font(Theme.body(14, .heavy)).foregroundStyle(.white.opacity(0.9))
                                StrokeText(text: t("شاهد إعلان", "Watch an ad"), size: 22)
                            }
                            Spacer()
                            HStack(spacing: 3) {
                                StrokeText(text: "+\(ar(Shop.adCoins))", size: 24, fill: Theme.gold, stroke: Theme.night, width: 2.5)
                                CoinIcon().frame(width: 30, height: 30)
                            }
                            .environment(\.layoutDirection, .leftToRight)
                        }
                        .padding(.horizontal, 16)
                    }
                    .buttonStyle(GameButtonStyle(fill: Color(hex: 0x2F7BEA), edge: Color(hex: 0x1A4AA6), height: 64))
                    if let m = shop.message {
                        Text(m).font(Theme.body(15, .heavy)).foregroundStyle(.white)
                            .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { shop.message = nil } }
                    }
                }
                .padding(.horizontal, 14).padding(.bottom, 12)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(hex: 0x0F2C66)).offset(y: 7)
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(LinearGradient(colors: [Color(hex: 0x3D7FDB), Color(hex: 0x24529F), Color(hex: 0x1B3E86)], startPoint: .top, endPoint: .bottom))
                        StarPattern(color: .white.opacity(0.07), spacing: 44).clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(.white.opacity(0.3), lineWidth: 2).padding(4)
                        RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Theme.night, lineWidth: 3)
                    }
                )
                .shadow(color: .black.opacity(0.4), radius: 10, y: 8)
            }
            .padding(.horizontal, 14)
        }
        .task { await shop.load() }
    }

    private func close() { withAnimation(.spring(response: 0.3)) { shop.open = false } }
}

struct PackCard: View {
    let pack: Shop.Pack
    let size: Int
    let price: String
    let busy: Bool
    let buy: () -> Void

    var body: some View {
        Button(action: buy) {
            VStack(spacing: 2) {
                ZStack {
                    // a soft glow behind the coins
                    Circle().fill(RadialGradient(colors: [Color(hex: 0xFFF2B0), Color(hex: 0xFFF2B0).opacity(0)], center: .center, startRadius: 4, endRadius: 60))
                        .frame(width: 130, height: 110)
                    Image(uiImage: UIImage(named: "coins\(size).png") ?? UIImage()).resizable().scaledToFit()
                        .frame(height: size == 3 ? 96 : 84)
                }
                .frame(height: 100)
                HStack(spacing: 3) {
                    StrokeText(text: ar(pack.coins), size: 26, fill: Theme.gold, stroke: Color(hex: 0x6B3A04), width: 2.5)
                    CoinIcon().frame(width: 22, height: 22)
                }
                .environment(\.layoutDirection, .leftToRight)
                Text(pack.name).font(Theme.body(14, .heavy)).foregroundStyle(Theme.ink.opacity(0.85))
                ZStack {
                    if busy { ProgressView().tint(.white) } else { StrokeText(text: price, size: 20, width: 2.2) }
                }
                .frame(maxWidth: .infinity).frame(height: 38)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: 0x7EDB52), Color(hex: 0x3FA826)], startPoint: .top, endPoint: .bottom))
                        .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.35)).frame(height: 10).padding(.horizontal, 8).padding(.top, 3) }
                )
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.night, lineWidth: 2.5))
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(hex: 0x2A7016)).offset(y: 4))
                .padding(.top, 4)
            }
            .padding(.horizontal, 9).padding(.top, 8).padding(.bottom, 12)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xFFFBF2), Color(hex: 0xFCE7C4)], startPoint: .top, endPoint: .bottom))
            )
            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(.white, lineWidth: 2).padding(3))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.night, lineWidth: 2.5))
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: 0xC9965A)).offset(y: 5)
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.night, lineWidth: 2.5).offset(y: 5)))
            .overlay(alignment: .top) {
                if let t = pack.tag {
                    Text(t).font(Theme.body(12, .heavy)).foregroundStyle(.white)
                        .padding(.horizontal, 9).padding(.vertical, 2)
                        .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0xFF6B5E), Color(hex: 0xD8352C)], startPoint: .top, endPoint: .bottom)))
                        .overlay(Capsule().strokeBorder(Theme.night, lineWidth: 1.8))
                        .offset(y: -9)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
