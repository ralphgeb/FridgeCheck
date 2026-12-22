import SwiftUI

struct PortfolioView: View {
    @EnvironmentObject var model: AppModel
    @State private var range: ChartRange = .m1
    @State private var scrub: ChartPoint?
    @State private var showIndex = true
    @State private var allActivity = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    valueCard
                    if let v = model.vsIndex { versusCard(v) }
                    mixCard
                    holdingsCard
                    cashCard
                    activityCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
                .readable()
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(tr("Portfolio", "محفظتي"))
            .navigationDestination(for: String.self) { t in
                if let c = Market.company(t) { CompanyView(company: c) }
            }
        }
    }

    // MARK: Value and chart

    private var valueCard: some View {
        let l = model.ledger
        // The line shows growth from investing only: rewards for learning are added money, not
        // gains, so they're taken out (otherwise every finished chapter looks like a +10% day).
        let idx = l.values.indices.filter { l.values[$0].day >= model.today - range.days }
        let first = idx.first
        let startValue = first.map { l.values[$0].value } ?? l.value
        let startGrowth = first.map { l.growth[$0] } ?? 1
        let pts: [ChartPoint] = idx.map { i in
            ChartPoint(day: l.values[i].day, value: startGrowth > 0 ? startValue * l.growth[i] / startGrowth : l.values[i].value)
        }
        let bench: [ChartPoint]? = {
            guard showIndex, let p0 = pts.first else { return nil }
            let base = MarketEngine.shared.price("N10", p0.day)
            return pts.map { ChartPoint(day: $0.day, value: p0.value * MarketEngine.shared.price("N10", $0.day) / base) }
        }()
        let scrubIndex = scrub.flatMap { s in idx.first { l.values[$0].day == s.day } }
        let shown = scrubIndex.map { l.values[$0].value } ?? l.value
        let pct: Double = {
            guard let f = first, let e = scrubIndex ?? idx.last, l.growth[f] > 0 else { return 0 }
            return l.growth[e] / l.growth[f] - 1
        }()
        let firstDay = first.map { l.values[$0].day }
        let added = l.addedByDay.filter { k, _ in k > (firstDay ?? .max) }.values.reduce(0, +)
        return VStack(alignment: .leading, spacing: 10) {
            Text(tr("Total value", "القيمة الإجمالية")).font(.small).foregroundStyle(Theme.ink2)
            Text(Fmt.money(shown, decimals: 2)).font(.hero).foregroundStyle(Theme.ink).minimumScaleFactor(0.6).lineLimit(1)
            HStack(spacing: 8) {
                ChangePill(change: pct, big: true)
                Text(scrub.map { Fmt.date($0.date, "d MMM") } ?? tr("from investing", "من الاستثمار")).font(.small).foregroundStyle(Theme.ink2)
                Spacer()
            }
            if added > 0 && scrub == nil {
                Label(tr("+\(Fmt.money(added)) earned from lessons this period. Not counted as growth.",
                         "+\(Fmt.money(added)) ربحتها من الدروس في هذه الفترة، ولا تُحسب نموًا."), systemImage: "gift.fill")
                    .font(.tiny).foregroundStyle(Theme.ink3)
            }
            if pts.count > 1 {
                PriceChart(points: pts, benchmark: bench, height: 200, baseline: nil) { scrub = $0 }
            } else {
                Text(tr("Your chart starts growing tomorrow morning.", "يبدأ رسمك بالنمو صباح الغد."))
                    .font(.small).foregroundStyle(Theme.ink2).frame(height: 120)
            }
            RangePicker(range: $range)
            HStack(spacing: 6) {
                Toggle(isOn: $showIndex) {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 1).stroke(Theme.ink3, style: StrokeStyle(lineWidth: 2, dash: [3, 3])).frame(width: 18, height: 2)
                        Text(tr("Compare with Numuu 10", "قارن مع نُمُوّ ١٠")).font(.small).foregroundStyle(Theme.ink2)
                    }
                }
                .tint(Theme.violet)
                InfoButton(item: .index)
            }
        }
        .card()
    }

    private func versusCard(_ v: (mine: Double, index: Double, days: Int)) -> some View {
        let ahead = v.mine >= v.index
        return HStack(spacing: 14) {
            IconTile(symbol: ahead ? "trophy.fill" : "flag.fill", color: ahead ? Theme.sun : Theme.sky, size: 44)
            VStack(alignment: .leading, spacing: 4) {
                Text(ahead ? tr("You're beating the market", "أنت تتفوّق على السوق") : tr("The market is ahead of you", "السوق متقدّم عليك"))
                    .font(.h3).foregroundStyle(Theme.ink)
                Text(tr("You \(Fmt.pct(v.mine)) · Numuu 10 \(Fmt.pct(v.index)) · \(v.days) days", "أنت \(Fmt.pct(v.mine)) · نُمُوّ ١٠ \(Fmt.pct(v.index)) · \(v.days) يومًا"))
                    .font(.small).foregroundStyle(Theme.ink2)
            }
        }
        .card()
    }

    // MARK: Mix

    private var mixCard: some View {
        let l = model.ledger
        let total = max(1, l.value)
        var slices: [(label: String, value: Double, color: Color)] = l.weights(model.today).compactMap { w in
            guard let c = Market.company(w.ticker) else { return nil }
            return (label: c.name.s, value: w.weight, color: c.color)
        }
        slices.append((label: tr("Cash", "النقد"), value: l.cash / total, color: Theme.ink3.opacity(0.5)))
        let biggest = l.weights(model.today).first
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(tr("Your mix", "مزيجك")).font(.h3).foregroundStyle(Theme.ink)
                Spacer()
                Chip(text: tr("\(l.sectors.count) business areas", "\(l.sectors.count) مجالات"), symbol: "square.grid.2x2.fill", color: Theme.mint)
            }
            HStack(spacing: 18) {
                ZStack {
                    Donut(slices: slices).frame(width: 130, height: 130)
                    VStack(spacing: 0) {
                        Text("\(l.holdings.count)").font(.rounded(26, .heavy)).foregroundStyle(Theme.ink)
                        Text(tr("investments", "استثمارات")).font(.tiny).foregroundStyle(Theme.ink2)
                    }
                }
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(Array(slices.prefix(6).enumerated()), id: \.offset) { _, s in
                        HStack(spacing: 8) {
                            Circle().fill(s.color).frame(width: 9, height: 9)
                            Text(s.label).font(.rounded(13, .medium)).foregroundStyle(Theme.ink).lineLimit(1)
                            Spacer(minLength: 4)
                            Text(Fmt.pct(s.value, sign: false, decimals: 0)).font(.rounded(13, .bold)).foregroundStyle(Theme.ink2)
                        }
                    }
                }
            }
            if let b = biggest, b.weight > 0.4, let c = Market.company(b.ticker) {
                Label(tr("\(c.name.s) is \(Int(b.weight * 100))% of everything. Think about spreading it out.", "\(c.name.s) تمثّل \(Int(b.weight * 100))٪ من كل شيء. فكّر في التوزيع."),
                      systemImage: "exclamationmark.triangle.fill").font(.small).foregroundStyle(Theme.tangerine)
            } else if l.holdings.count >= 3 {
                Label(tr("Nicely spread out. One bad day can't sink you.", "توزيع جيد. يوم سيئ واحد لن يُغرقك."), systemImage: "checkmark.seal.fill")
                    .font(.small).foregroundStyle(Theme.up)
            }
        }
        .card()
    }

    // MARK: Holdings

    private var holdingsCard: some View {
        let l = model.ledger
        let hs = l.holdings.values.sorted { l.holdingValue($0, model.today) > l.holdingValue($1, model.today) }
        return VStack(alignment: .leading, spacing: 4) {
            Text(tr("What you own", "ما تملكه")).font(.h3).foregroundStyle(Theme.ink).padding(.bottom, 6)
            if hs.isEmpty {
                EmptyCard(symbol: "cart.fill", title: tr("Nothing yet", "لا شيء بعد"),
                          text: tr("Head to the Market and make your first trade. It's practice money, so go for it!", "اذهب إلى السوق ونفّذ صفقتك الأولى. إنه مال للتدريب، فانطلق!"))
            }
            ForEach(hs) { h in
                if let c = h.company {
                    NavigationLink(value: c.ticker) {
                        HStack(spacing: 12) {
                            IconTile(symbol: c.symbol, color: c.color, size: 42)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(c.name.s).font(.h3).foregroundStyle(Theme.ink).lineLimit(1)
                                Text(tr("\(Fmt.shares(h.shares)) shares", "\(Fmt.shares(h.shares)) سهم")).font(.small).foregroundStyle(Theme.ink2)
                            }
                            Spacer()
                            let v = l.holdingValue(h, model.today)
                            VStack(alignment: .trailing, spacing: 3) {
                                Text(Fmt.money(v, decimals: 2)).font(.rounded(16, .bold)).foregroundStyle(Theme.ink)
                                ChangePill(change: h.cost > 0 ? v / h.cost - 1 : 0)
                            }
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    private var cashCard: some View {
        let l = model.ledger
        return HStack(spacing: 12) {
            IconTile(symbol: "banknote.fill", color: Theme.ink3, size: 42)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) { Text(tr("Cash", "النقد")).font(.h3).foregroundStyle(Theme.ink); InfoButton(item: .cash) }
                Text(tr("Ready to invest", "جاهز للاستثمار")).font(.small).foregroundStyle(Theme.ink2)
            }
            Spacer()
            Text(Fmt.money(l.cash, decimals: 2)).font(.rounded(17, .bold)).foregroundStyle(Theme.ink)
        }
        .card()
    }

    // MARK: Activity

    private struct Row: Identifiable {
        let id: String
        let day: Int
        let order: Double
        let symbol: String
        let color: Color
        let title: String
        let detail: String
        let amount: Double
        let reason: TradeReason?
    }

    private var rows: [Row] {
        let l = model.ledger
        var out: [Row] = []
        for t in model.state.trades {
            let c = Market.company(t.ticker)
            out.append(Row(id: t.id.uuidString, day: t.day, order: t.date.timeIntervalSince1970, symbol: t.side == .buy ? "plus.circle.fill" : "minus.circle.fill",
                           color: t.side == .buy ? Theme.up : Theme.down,
                           title: t.side == .buy ? tr("Bought \(c?.name.s ?? t.ticker)", "شراء \(c?.name.s ?? t.ticker)") : tr("Sold \(c?.name.s ?? t.ticker)", "بيع \(c?.name.s ?? t.ticker)"),
                           detail: tr("\(Fmt.shares(t.shares)) shares at \(Fmt.price(t.price))", "\(Fmt.shares(t.shares)) سهم بسعر \(Fmt.price(t.price))"),
                           amount: t.side == .buy ? -t.amount : t.amount, reason: t.reason))
        }
        for d in l.dividends {
            let c = Market.company(d.ticker)
            out.append(Row(id: d.id, day: d.day, order: 0, symbol: "gift.fill", color: Theme.teal,
                           title: tr("Dividend from \(c?.name.s ?? d.ticker)", "توزيعات من \(c?.name.s ?? d.ticker)"),
                           detail: tr("A share of the profit, paid in cash", "حصة من الربح تُدفع نقدًا"), amount: d.amount, reason: nil))
        }
        for b in model.state.bonuses {
            out.append(Row(id: b.id.uuidString, day: b.day, order: 1, symbol: "star.circle.fill", color: Theme.sun,
                           title: b.title.s, detail: tr("Earned by learning", "ربحتها بالتعلّم"), amount: b.amount, reason: nil))
        }
        return out.sorted { ($0.day, $0.order) > ($1.day, $1.order) }
    }

    private var activityCard: some View {
        let all = rows
        let shown = allActivity ? all : Array(all.prefix(8))
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(tr("Activity and journal", "النشاط والمذكرات")).font(.h3).foregroundStyle(Theme.ink)
                Spacer()
                if all.count > 8 {
                    Button(allActivity ? tr("Less", "أقل") : tr("All", "الكل")) { withAnimation { allActivity.toggle() } }
                        .font(.rounded(14, .semibold))
                }
            }
            if all.isEmpty {
                Text(tr("Trades, dividends and rewards show up here.", "تظهر هنا الصفقات والتوزيعات والمكافآت.")).font(.small).foregroundStyle(Theme.ink2)
            }
            ForEach(shown) { r in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: r.symbol).font(.title3).foregroundStyle(r.color).frame(width: 28)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(r.title).font(.rounded(15, .semibold)).foregroundStyle(Theme.ink)
                        Text("\(Fmt.shortDate(MarketEngine.shared.date(of: r.day))) · \(r.detail)").font(.small).foregroundStyle(Theme.ink2)
                        if let reason = r.reason {
                            Label(reason.text.s, systemImage: reason.symbol).font(.tiny).foregroundStyle(Theme.violet)
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Theme.violet.opacity(0.1), in: Capsule())
                        }
                    }
                    Spacer()
                    Text(Fmt.money(r.amount, decimals: 2, sign: true)).font(.rounded(14, .bold))
                        .foregroundStyle(r.amount >= 0 ? Theme.up : Theme.ink2)
                }
                .padding(.vertical, 4)
            }
        }
        .card()
    }
}
