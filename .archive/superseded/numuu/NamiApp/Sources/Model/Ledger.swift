import Foundation

struct Holding: Identifiable, Hashable {
    let ticker: String
    var shares: Double
    var cost: Double          // what was paid for the shares still held
    var since: Int            // market day this position was opened
    var id: String { ticker }
    var avgCost: Double { shares > 0 ? cost / shares : 0 }
    var company: Company? { Market.company(ticker) }
}

struct Dividend: Hashable, Identifiable {
    let day: Int
    let ticker: String
    let amount: Double
    var id: String { "\(day)-\(ticker)" }
}

/// The practice account, rebuilt from the list of trades and bonuses against the market's
/// prices. Replaying (instead of storing balances) means nothing can ever get out of sync.
struct Ledger {
    var cash: Double = Market.startingCash
    var holdings: [String: Holding] = [:]
    var dividends: [Dividend] = []
    var realized: Double = 0
    var bonusTotal: Double = 0
    var values: [(day: Int, value: Double)] = []
    /// Growth from investing only, starting at 1: bonuses (money added) are taken out, dividends
    /// count as growth. Parallel to `values`. Used so a N$1,000 reward doesn't look like a +10% day.
    var growth: [Double] = []
    /// Bonuses received each day, for "money added" notes on charts.
    var addedByDay: [Int: Double] = [:]
    var minValueBelowStart = false
    var cameBack = false

    static func build(_ state: AppState, through today: Int) -> Ledger {
        let m = MarketEngine.shared
        var l = Ledger()
        let start = state.startDay
        guard today >= start else { return l }
        m.ensure(today)
        let tradesByDay = Dictionary(grouping: state.trades, by: \.day)
        let bonusByDay = Dictionary(grouping: state.bonuses, by: \.day)

        for d in start...today {
            // dividends go to whoever owned the shares when the day began
            for (t, h) in l.holdings where h.shares > 0 {
                if let c = Market.company(t), m.isDividendDay(c, d) {
                    let amount = h.shares * m.price(t, d - 1) * c.dividendYield / 4
                    l.cash += amount
                    l.dividends.append(Dividend(day: d, ticker: t, amount: amount))
                }
            }
            var added = 0.0
            for b in bonusByDay[d] ?? [] {
                l.cash += b.amount
                l.bonusTotal += b.amount
                added += b.amount
            }
            if added != 0 { l.addedByDay[d] = added }
            for tr in (tradesByDay[d] ?? []).sorted(by: { $0.date < $1.date }) {
                var h = l.holdings[tr.ticker] ?? Holding(ticker: tr.ticker, shares: 0, cost: 0, since: d)
                if tr.side == .buy {
                    if h.shares <= 0.000001 { h.since = d; h.cost = 0; h.shares = 0 }
                    h.shares += tr.shares
                    h.cost += tr.amount
                    l.cash -= tr.amount
                } else {
                    let sold = min(tr.shares, h.shares)
                    let costPart = h.avgCost * sold
                    l.realized += sold * tr.price - costPart
                    h.shares -= sold
                    h.cost -= costPart
                    l.cash += sold * tr.price
                }
                if h.shares <= 0.000001 { l.holdings[tr.ticker] = nil } else { l.holdings[tr.ticker] = h }
            }
            let v = l.cash + l.holdings.values.reduce(0) { $0 + $1.shares * m.price($1.ticker, d) }
            if let prev = l.values.last?.value, prev > 0, let g = l.growth.last {
                l.growth.append(g * max(0, (v - added) / prev))
            } else {
                l.growth.append(1)
            }
            l.values.append((d, v))
            let base = Market.startingCash + l.bonusTotal
            if v < base * 0.98 { l.minValueBelowStart = true }
            if l.minValueBelowStart && v > base * 1.01 { l.cameBack = true }
        }
        return l
    }

    var value: Double { values.last?.value ?? cash }

    func holdingValue(_ h: Holding, _ day: Int) -> Double { h.shares * MarketEngine.shared.price(h.ticker, day) }

    var invested: Double { value - cash }

    /// Money put in: the starting N$10,000 plus everything earned by learning.
    var contributed: Double { Market.startingCash + bonusTotal }
    var gain: Double { value - contributed }
    var gainPct: Double { contributed > 0 ? gain / contributed : 0 }

    func weights(_ day: Int) -> [(ticker: String, weight: Double)] {
        let total = max(value, 1)
        return holdings.values.map { (ticker: $0.ticker, weight: holdingValue($0, day) / total) }.sorted { $0.weight > $1.weight }
    }

    var sectors: Set<Sector> {
        Set(holdings.values.compactMap { $0.company?.sector }.filter { $0 != .savings })
    }

    func dayChange(_ day: Int) -> Double {
        guard values.count >= 2 else { return 0 }
        let a = values[values.count - 2].value, b = values[values.count - 1].value
        return a > 0 ? b / a - 1 : 0
    }

    func dayChangeAmount() -> Double {
        guard values.count >= 2 else { return 0 }
        return values[values.count - 1].value - values[values.count - 2].value
    }
}
