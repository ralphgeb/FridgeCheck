import SwiftUI

/// Buying or selling: type an amount on a big keypad, see what it means, say why, confirm.
struct TradeSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let company: Company
    let side: TradeSide

    @State private var text = ""
    @State private var reason: TradeReason?
    @State private var sellAll = false
    @State private var done = false

    private var price: Double { model.price(company.ticker) }
    private var holding: Holding? { model.ledger.holdings[company.ticker] }
    private var maxAmount: Double {
        side == .buy ? model.ledger.cash : (holding?.shares ?? 0) * price
    }
    private var amount: Double { sellAll ? maxAmount : (Double(text) ?? 0) }
    private var shares: Double { sellAll ? (holding?.shares ?? 0) : amount / max(price, 0.0001) }
    private var tooMuch: Bool { amount > maxAmount + 0.005 }
    private var valid: Bool { amount >= 1 && !tooMuch }
    private var color: Color { side == .buy ? Theme.up : Theme.down }

    var body: some View {
        NavigationStack {
            Group {
                if done { success } else { form }
            }
            .background(Theme.bg.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.body.bold()).foregroundStyle(Theme.ink2) }
                }
                ToolbarItem(placement: .principal) {
                    Text(side == .buy ? tr("Buy \(company.name.s)", "شراء \(company.name.s)") : tr("Sell \(company.name.s)", "بيع \(company.name.s)"))
                        .font(.h3)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var form: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text(amountString).font(.system(size: 52, weight: .bold, design: .rounded))
                        .foregroundStyle(tooMuch ? Theme.down : Theme.ink)
                        .minimumScaleFactor(0.5).lineLimit(1)
                        .contentTransition(.numericText())
                    Text(tooMuch ? (side == .buy ? tr("Not enough cash", "النقد غير كافٍ") : tr("You don't own that much", "لا تملك هذا القدر"))
                         : tr("≈ \(Fmt.shares(shares)) shares at \(Fmt.price(price))", "≈ \(Fmt.shares(shares)) سهم بسعر \(Fmt.price(price))"))
                        .font(.small).foregroundStyle(tooMuch ? Theme.down : Theme.ink2)
                }
                .padding(.top, 10)

                presets
                warnings
                reasons
                Keypad(text: $text) { sellAll = false }
                Button(action: confirm) {
                    Text(side == .buy ? tr("Buy now", "اشترِ الآن") : tr("Sell now", "بِع الآن"))
                }
                .buttonStyle(BigButton(color: color, disabled: !valid))
                .disabled(!valid)
                Text(side == .buy ? tr("Cash available: \(Fmt.money(model.ledger.cash, decimals: 2))", "النقد المتاح: \(Fmt.money(model.ledger.cash, decimals: 2))")
                                  : tr("You own \(Fmt.shares(holding?.shares ?? 0)) shares", "تملك \(Fmt.shares(holding?.shares ?? 0)) سهم"))
                    .font(.small).foregroundStyle(Theme.ink2)
            }
            .padding(16)
            .readable(520)
        }
    }

    private var amountString: String {
        if sellAll { return Fmt.money(maxAmount, decimals: 2) }
        return "\u{2066}N$\(text.isEmpty ? "0" : text)\u{2069}"
    }

    private var presets: some View {
        HStack(spacing: 8) {
            if side == .buy {
                preset("N$100", 100)
                preset("N$500", 500)
                preset("25%", maxAmount * 0.25)
                preset(tr("Max", "الكل"), maxAmount)
            } else {
                preset("25%", maxAmount * 0.25)
                preset("50%", maxAmount * 0.5)
                Button {
                    Haptics.tap(); sellAll = true; text = ""
                } label: { presetLabel(tr("All", "الكل"), on: sellAll) }.buttonStyle(.plain)
            }
        }
    }

    private func preset(_ label: String, _ v: Double) -> some View {
        Button {
            Haptics.tap()
            sellAll = false
            text = String(format: "%.2f", max(0, floor(min(v, maxAmount) * 100) / 100))
            if text.hasSuffix(".00") { text = String(text.dropLast(3)) }
        } label: { presetLabel(label, on: false) }
        .buttonStyle(.plain)
    }

    private func presetLabel(_ s: String, on: Bool) -> some View {
        Text(s).font(.rounded(14, .bold))
            .foregroundStyle(on ? .white : Theme.ink)
            .frame(maxWidth: .infinity).padding(.vertical, 10)
            .background(on ? color : Theme.card, in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: on ? 0 : 1))
            .environment(\.layoutDirection, .leftToRight)
    }

    /// Gentle nudges that teach: big slices, wild companies, results tomorrow.
    @ViewBuilder private var warnings: some View {
        let l = model.ledger
        let after = (holding.map { $0.shares * price } ?? 0) + (side == .buy ? amount : -amount)
        let weight = after / max(1, l.value)
        VStack(spacing: 8) {
            if side == .buy && weight > 0.4 && amount > 0 && company.kind == .stock {
                tip("exclamationmark.triangle.fill", Theme.tangerine,
                    tr("This would be \(Int(weight * 100))% of your money in one company. That's a lot of eggs in one basket!",
                       "سيصبح \(Int(weight * 100))٪ من مالك في شركة واحدة. هذا بيض كثير في سلة واحدة!"))
            }
            if side == .buy && company.riskLevel >= 5 {
                tip("hare.fill", Theme.coral, tr("\(company.name.s) is one of the wildest shares in Numuu. It can jump, or drop, 10% in a day.",
                                                  "\(company.name.s) من أكثر الأسهم جموحًا في نُمُوّ. قد تقفز أو تهبط ١٠٪ في يوم."))
            }
            if MarketEngine.shared.isResultsDay(company, model.today + 1) {
                tip("calendar.badge.exclamationmark", Theme.pink, tr("Results come out tomorrow: expect a bigger move than usual.", "النتائج تصدر غدًا: توقّع تحركًا أكبر من المعتاد."))
            }
            if side == .sell, let h = holding, amount > 0 {
                let gain = shares * (price - h.avgCost)
                tip(gain >= 0 ? "checkmark.seal.fill" : "arrow.down.right.circle.fill", gain >= 0 ? Theme.up : Theme.down,
                    gain >= 0 ? tr("You'd lock in a profit of \(Fmt.money(gain, decimals: 2)).", "ستثبّت ربحًا قدره \(Fmt.money(gain, decimals: 2)).")
                              : tr("You'd lock in a loss of \(Fmt.money(-gain, decimals: 2)). Is the company really worse, or is it just a dip?", "ستثبّت خسارة قدرها \(Fmt.money(-gain, decimals: 2)). هل الشركة أسوأ حقًا أم هو هبوط مؤقت؟"))
            }
        }
    }

    private func tip(_ s: String, _ c: Color, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: s).foregroundStyle(c)
            Text(text).font(.rounded(14, .medium)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(c.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var reasons: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(tr("Why?", "لماذا؟")).font(.h3).foregroundStyle(Theme.ink)
                Text(tr("Investors write it down", "المستثمرون يدوّنون السبب")).font(.small).foregroundStyle(Theme.ink2)
            }
            FlowLayout(spacing: 8) {
                ForEach(side == .buy ? TradeReason.forBuy : TradeReason.forSell) { r in
                    Button {
                        Haptics.tap()
                        reason = reason == r ? nil : r
                    } label: {
                        Label(r.text.s, systemImage: r.symbol)
                            .font(.rounded(13, .semibold))
                            .foregroundStyle(reason == r ? .white : Theme.ink)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(reason == r ? Theme.violet : Theme.card, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: reason == r ? 0 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func confirm() {
        let ok = side == .buy ? model.buy(company.ticker, amount: amount, reason: reason)
                              : model.sell(company.ticker, shares: shares, reason: reason)
        if ok { withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { done = true } }
    }

    private var success: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().fill(color.opacity(0.15)).frame(width: 150, height: 150)
                Image(systemName: "checkmark.circle.fill").font(.system(size: 80)).foregroundStyle(color)
            }
            Text(side == .buy ? tr("You bought \(company.name.s)!", "اشتريت \(company.name.s)!") : tr("You sold \(company.name.s)", "بعت \(company.name.s)"))
                .font(.big).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            Text(tr("\(Fmt.shares(shares)) shares for \(Fmt.money(amount, decimals: 2))", "\(Fmt.shares(shares)) سهم مقابل \(Fmt.money(amount, decimals: 2))"))
                .font(.h3).foregroundStyle(Theme.ink2)
            Text(tr("Prices move again tomorrow at 6:00. Come back to see how it went.", "تتحرك الأسعار مجددًا غدًا في السادسة. عُد لترى النتيجة."))
                .font(.body2).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
            Spacer()
            Button(tr("Done", "تم")) { dismiss() }.buttonStyle(BigButton(color: color))
        }
        .padding(24)
        .overlay { Confetti().ignoresSafeArea() }
    }
}

struct Keypad: View {
    @Binding var text: String
    var changed: () -> Void = {}
    private let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "⌫"]
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(keys, id: \.self) { k in
                Button { press(k) } label: {
                    Group {
                        if k == "⌫" { Image(systemName: "delete.left.fill") } else { Text(k) }
                    }
                    .font(.rounded(24, .semibold))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private func press(_ k: String) {
        Haptics.tap()
        changed()
        switch k {
        case "⌫": if !text.isEmpty { text.removeLast() }
        case ".": if !text.contains(".") { text += text.isEmpty ? "0." : "." }
        default:
            if let dot = text.firstIndex(of: "."), text.distance(from: dot, to: text.endIndex) > 2 { return }
            if text == "0" { text = k } else if text.count < 8 { text += k }
        }
    }
}

/// Wraps chips onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > width, x > 0 { x = 0; y += row + spacing; row = 0 }
            x += sz.width + spacing
            row = max(row, sz.height)
        }
        return CGSize(width: width, height: y + row)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rtl = false
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += row + spacing; row = 0 }
            s.place(at: CGPoint(x: rtl ? bounds.maxX - (x - bounds.minX) - sz.width : x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            row = max(row, sz.height)
        }
    }
}
