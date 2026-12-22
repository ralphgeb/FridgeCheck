import SwiftUI

struct CompanyView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let company: Company

    @State private var range: ChartRange = .m1
    @State private var scrub: ChartPoint?
    @State private var trade: TradeSide?

    private var m: MarketEngine { MarketEngine.shared }

    var body: some View {
        let points = m.series(company.ticker, from: model.today - range.days, to: model.today).map { ChartPoint(day: $0.day, value: $0.price) }
        let first = points.first?.value ?? 0
        let shown = scrub?.value ?? model.price(company.ticker)
        let ch = first > 0 ? shown / first - 1 : 0
        let unlocked = model.isUnlocked(company)

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    IconTile(symbol: company.symbol, color: company.color, size: 54)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(company.name.s).font(.h2).foregroundStyle(Theme.ink)
                        HStack(spacing: 6) {
                            Text(company.ticker).font(.tiny).foregroundStyle(Theme.ink2)
                            Chip(text: company.sector.name.s, symbol: company.sector.symbol, color: company.color)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(Fmt.price(shown)).font(.hero).foregroundStyle(Theme.ink).contentTransition(.numericText())
                    HStack(spacing: 8) {
                        ChangePill(change: ch, big: true)
                        Text(scrub.map { Fmt.date($0.date, "d MMM yyyy") } ?? rangeLabel).font(.small).foregroundStyle(Theme.ink2)
                    }
                }
                PriceChart(points: points) { scrub = $0 }
                RangePicker(range: $range)
                    .onChange(of: range) { _, r in if r == .y1 || r == .all { model.state.sawLongChart = true; model.checkHomework() } }

                if unlocked { position } else { lockedCard }
                if unlocked { tradeButtons }

                todayCard
                aboutCard
                factsCard
                newsCard
            }
            .padding(16)
            .padding(.bottom, 30)
            .readable()
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.tap()
                    if let i = model.state.watchlist.firstIndex(of: company.ticker) { model.state.watchlist.remove(at: i) }
                    else { model.state.watchlist.append(company.ticker) }
                } label: {
                    Image(systemName: model.state.watchlist.contains(company.ticker) ? "star.fill" : "star")
                        .foregroundStyle(Theme.sun)
                }
            }
        }
        .sheet(item: $trade) { side in
            TradeSheet(company: company, side: side).presentationDetents([.large])
        }
    }

    private var rangeLabel: String {
        switch range {
        case .w1: tr("past week", "الأسبوع الماضي")
        case .m1: tr("past month", "الشهر الماضي")
        case .m3: tr("past 3 months", "آخر ٣ أشهر")
        case .y1: tr("past year", "السنة الماضية")
        case .all: tr("since Numuu began", "منذ بداية نُمُوّ")
        }
    }

    @ViewBuilder private var position: some View {
        if let h = model.ledger.holdings[company.ticker] {
            let value = h.shares * model.price(company.ticker)
            let gain = value - h.cost
            VStack(alignment: .leading, spacing: 12) {
                Text(tr("Your position", "استثمارك")).font(.h3).foregroundStyle(Theme.ink)
                HStack {
                    fact(tr("Value", "القيمة"), Fmt.money(value, decimals: 2))
                    fact(tr("Shares", "الأسهم"), Fmt.shares(h.shares))
                    fact(tr("Gain", "الربح"), Fmt.money(gain, decimals: 2, sign: true), color: Theme.change(gain))
                }
                HStack(spacing: 6) {
                    Text(tr("Average cost \(Fmt.price(h.avgCost)) · owned \(model.today - h.since) days", "متوسط التكلفة \(Fmt.price(h.avgCost)) · منذ \(model.today - h.since) يومًا"))
                        .font(.small).foregroundStyle(Theme.ink2)
                    InfoButton(item: .avgCost)
                }
            }
            .card()
        }
    }

    private var lockedCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.fill").font(.title2).foregroundStyle(Theme.ink3)
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("Locked for now", "مقفل حاليًا")).font(.h3).foregroundStyle(Theme.ink)
                Text(tr("Finish Chapter \(company.unlockChapter ?? 1) in Learn to trade \(company.name.s). Riskier things unlock once you know how they work.",
                        "أنهِ الفصل \(company.unlockChapter ?? 1) في تبويب التعلّم لتتداول \(company.name.s). الأشياء الأخطر تُفتح عندما تفهم كيف تعمل."))
                    .font(.small).foregroundStyle(Theme.ink2)
            }
        }
        .card()
    }

    private var tradeButtons: some View {
        HStack(spacing: 12) {
            Button { trade = .buy } label: { Label(tr("Buy", "شراء"), systemImage: "plus") }
                .buttonStyle(BigButton(color: Theme.up))
            if model.ledger.holdings[company.ticker] != nil {
                Button { trade = .sell } label: { Label(tr("Sell", "بيع"), systemImage: "minus") }
                    .buttonStyle(BigButton(color: Theme.down))
            }
        }
    }

    private var todayCard: some View {
        let r = m.reason(company.ticker, model.today)
        return VStack(alignment: .leading, spacing: 10) {
            Text(tr("Why it moved today", "لماذا تحرّك اليوم")).font(.h3).foregroundStyle(Theme.ink)
            NewsRow(item: r)
        }
        .card()
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(tr("What it does", "ماذا تفعل")).font(.h3).foregroundStyle(Theme.ink)
            Text(company.about.s).font(.body2).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            Label(company.makes.s, systemImage: "banknote.fill").font(.small).foregroundStyle(Theme.ink2)
        }
        .card()
    }

    private var factsCard: some View {
        let lo = m.low(company.ticker, days: 365, upTo: model.today)
        let hi = m.high(company.ticker, days: 365, upTo: model.today)
        let p = model.price(company.ticker)
        let next = (1...95).first { m.isResultsDay(company, model.today + $0) }
        return VStack(alignment: .leading, spacing: 14) {
            Text(tr("Key facts", "حقائق أساسية")).font(.h3).foregroundStyle(Theme.ink)
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) { Text(tr("Risk", "المخاطرة")).font(.small).foregroundStyle(Theme.ink2); InfoButton(item: .risk) }
                    HStack(spacing: 8) { RiskDots(level: company.riskLevel); Text(company.riskName.s).font(.rounded(14, .bold)).foregroundStyle(Theme.ink) }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    HStack(spacing: 4) { Text(tr("Dividend", "التوزيعات")).font(.small).foregroundStyle(Theme.ink2); InfoButton(item: .dividend) }
                    Text(company.dividendYield > 0 ? tr("\(Fmt.pct(company.dividendYield, sign: false)) a year", "\(Fmt.pct(company.dividendYield, sign: false)) سنويًا") : tr("None", "لا يوجد"))
                        .font(.rounded(14, .bold)).foregroundStyle(Theme.ink)
                }
            }
            if company.kind != .savings {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) { Text(tr("1-year range", "نطاق السنة")).font(.small).foregroundStyle(Theme.ink2); InfoButton(item: .range) }
                    GeometryReader { g in
                        let x = hi > lo ? (p - lo) / (hi - lo) : 0.5
                        ZStack(alignment: .leading) {
                            Capsule().fill(LinearGradient(colors: [Theme.down, Theme.sun, Theme.up], startPoint: .leading, endPoint: .trailing)).frame(height: 6)
                            Circle().fill(Theme.ink).frame(width: 14, height: 14).offset(x: g.size.width * x - 7)
                        }
                    }
                    .frame(height: 14)
                    HStack {
                        Text(Fmt.price(lo)).font(.tiny).foregroundStyle(Theme.ink2)
                        Spacer()
                        Text(Fmt.price(hi)).font(.tiny).foregroundStyle(Theme.ink2)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
            }
            if let next, company.kind == .stock {
                Label(next == 1 ? tr("Shares results tomorrow", "تعلن نتائجها غدًا") : tr("Next results in \(next) days", "النتائج التالية بعد \(next) يومًا"),
                      systemImage: "calendar").font(.small).foregroundStyle(Theme.ink2)
            }
        }
        .card()
    }

    private var newsCard: some View {
        let items = (0..<120).flatMap { back -> [NewsItem] in
            m.news(model.today - back).filter { $0.ticker == company.ticker && $0.kind != .earningsSoon }
        }.prefix(6)
        return Group {
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text(tr("News", "الأخبار")).font(.h3).foregroundStyle(Theme.ink)
                    ForEach(Array(items)) { n in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(Fmt.shortDate(m.date(of: n.day))).font(.tiny).foregroundStyle(Theme.ink3)
                            NewsRow(item: n, expanded: false)
                        }
                    }
                }
                .card()
            }
        }
    }

    private func fact(_ label: String, _ value: String, color: Color = Theme.ink) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.small).foregroundStyle(Theme.ink2)
            Text(value).font(.rounded(16, .bold)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension TradeSide: Identifiable { var id: String { rawValue } }
