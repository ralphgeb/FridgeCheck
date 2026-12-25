import Foundation

/// A tiny, fast random generator with a fixed seed, so every phone makes the same market:
/// a whole class sees the same prices and the same news on the same morning.
struct SeededRandom {
    var state: UInt64
    init(_ seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
    mutating func normal() -> Double {
        let u1 = max(unit(), 1e-12), u2 = unit()
        return sqrt(-2 * log(u1)) * cos(2 * .pi * u2)
    }
    mutating func pick(_ n: Int) -> Int { Int(next() % UInt64(max(n, 1))) }
}

/// What made one company move on one day.
struct MoveParts {
    var market: Double = 0
    var sector: Double = 0
    var own: Double = 0
    var event: Double = 0
    var total: Double { market + sector + own + event }
}

/// Nami's market. Day 0 is 1 June 2025; a new market day starts every morning at 6:00, and
/// prices then stay put all day, so a kid has the whole day to think before deciding.
final class MarketEngine {
    static let shared = MarketEngine()

    static let dayStartHour = 6
    let epoch: Date
    private let calendar = Calendar.current

    private(set) var closes: [String: [Double]] = [:]
    private(set) var parts: [String: [MoveParts]] = [:]
    private(set) var stories: [[NewsItem]] = []     // by day: the events that happened
    private(set) var marketMove: [Double] = []
    private var through = -1

    private init() {
        var c = DateComponents()
        c.year = 2025; c.month = 6; c.day = 1; c.hour = 0
        epoch = Calendar.current.date(from: c) ?? Date(timeIntervalSince1970: 1_748_736_000)
    }

    // MARK: Days

    /// Which market day a moment belongs to (before 6:00 still counts as yesterday).
    func day(for date: Date = Date()) -> Int {
        let shifted = date.addingTimeInterval(-Double(Self.dayStartHour) * 3600)
        let start = calendar.startOfDay(for: epoch)
        let d = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: shifted)).day ?? 0
        return max(1, d)
    }

    var today: Int { day() }

    func date(of day: Int) -> Date {
        calendar.date(byAdding: .day, value: day, to: calendar.startOfDay(for: epoch)) ?? epoch
    }

    /// When the market day `day` opens (6:00 that morning).
    func opening(of day: Int) -> Date {
        calendar.date(bySettingHour: Self.dayStartHour, minute: 0, second: 0, of: date(of: day)) ?? date(of: day)
    }

    // MARK: Prices

    func price(_ ticker: String, _ day: Int) -> Double {
        ensure(day)
        guard let s = closes[ticker], !s.isEmpty else { return 0 }
        return s[min(max(0, day), s.count - 1)]
    }

    func change(_ ticker: String, _ day: Int, over days: Int = 1) -> Double {
        let now = price(ticker, day), then = price(ticker, day - days)
        return then > 0 ? now / then - 1 : 0
    }

    func series(_ ticker: String, from: Int, to: Int) -> [(day: Int, price: Double)] {
        ensure(to)
        let a = max(0, from)
        guard a <= to, let s = closes[ticker] else { return [] }
        return (a...to).map { ($0, s[$0]) }
    }

    func high(_ ticker: String, days: Int, upTo day: Int) -> Double {
        series(ticker, from: day - days, to: day).map(\.price).max() ?? 0
    }

    func low(_ ticker: String, days: Int, upTo day: Int) -> Double {
        series(ticker, from: day - days, to: day).map(\.price).min() ?? 0
    }

    // MARK: News

    /// The events of one day (company news, results, the market), biggest first.
    func news(_ day: Int) -> [NewsItem] {
        ensure(day + 1)
        guard day >= 0, day < stories.count else { return [] }
        return stories[day].sorted { abs($0.move) > abs($1.move) }
    }

    /// Why a company moved on a day: its own news if it had any, otherwise the market,
    /// its sector, or just the everyday wiggle.
    func reason(_ ticker: String, _ day: Int) -> NewsItem {
        ensure(day)
        let move = change(ticker, day)
        if let own = stories[safe: day]?.first(where: { $0.ticker == ticker && $0.kind != .earningsSoon && $0.kind != .dividend }) {
            return own
        }
        guard let c = Market.company(ticker) else {
            return NewsItem(day: day, ticker: ticker, kind: .wiggle, title: T("", ""), why: T("", ""), move: move)
        }
        let p = parts[ticker]?[safe: day] ?? MoveParts()
        let name = ["name": c.name.en], nameAr = ["name": c.name.ar]
        func fill(_ t: (T, T), _ en: [String: String], _ ar: [String: String]) -> (T, T) {
            (T(t.0.en.filled(en), t.0.ar.filled(ar)), T(t.1.en.filled(en), t.1.ar.filled(ar)))
        }
        if c.kind == .fund {
            return NewsItem(day: day, ticker: ticker, kind: .withMarket,
                            title: T("The whole market moved \(move >= 0 ? "up" : "down")", move >= 0 ? "السوق كله ارتفع" : "السوق كله انخفض"),
                            why: T("The index owns all 10 companies, so it moves with their average.", "المؤشر يملك الشركات العشر كلها، لذلك يتحرك مع متوسطها."), move: move)
        }
        if c.kind == .savings {
            return NewsItem(day: day, ticker: ticker, kind: .wiggle,
                            title: T("Interest added", "أُضيفت الفائدة"),
                            why: T("Safe Saver grows a tiny bit every day and never falls.", "الحصّالة الآمنة تنمو قليلًا كل يوم ولا تنخفض أبدًا."), move: move)
        }
        let big = max(abs(p.market), abs(p.sector), abs(p.own))
        let t: (T, T)
        let kind: NewsKind
        if abs(move) < c.vol * 0.6 {
            t = fill(NewsBook.wiggle, name, nameAr); kind = .wiggle
        } else if big == abs(p.own) {
            t = fill(move >= 0 ? NewsBook.moreBuyers : NewsBook.moreSellers, name, nameAr); kind = .wiggle
        } else if big == abs(p.market) {
            t = fill(NewsBook.withMarket, name, nameAr); kind = .withMarket
        } else {
            t = fill(NewsBook.withSector, ["sector": c.sector.name.en], ["sector": c.sector.name.ar]); kind = .withSector
        }
        return NewsItem(day: day, ticker: ticker, kind: kind, title: t.0, why: t.1, move: move)
    }

    /// Companies sharing results tomorrow (so today's brief can warn about it).
    func resultsTomorrow(_ day: Int) -> [Company] {
        Market.stocks.filter { isResultsDay($0, day + 1) }
    }

    func isResultsDay(_ c: Company, _ day: Int) -> Bool {
        guard c.kind == .stock, let i = Market.stocks.firstIndex(of: c) else { return false }
        return day > 0 && (day + i * 9 + 4) % 91 == 0
    }

    func isDividendDay(_ c: Company, _ day: Int) -> Bool { c.dividendYield > 0 && isResultsDay(c, day) }

    // MARK: Making the market

    func ensure(_ day: Int) {
        let target = max(day, 1)
        if target <= through { return }
        if through < 0 {
            for c in Market.all {
                closes[c.ticker] = [c.startPrice]
                parts[c.ticker] = [MoveParts()]
            }
            stories = [[]]
            marketMove = [0]
            through = 0
        }
        while through < target {
            through += 1
            generate(through)
        }
    }

    private func generate(_ d: Int) {
        var rng = SeededRandom(UInt64(d) &* 0x2545F4914F6CDD1D &+ 7)
        var todays: [NewsItem] = []

        // the whole market: a small upward drift, a daily wobble, and now and then a big day
        var market = 0.0002 + 0.0075 * rng.normal()
        var marketEvent = 0.0
        if rng.unit() < 0.025 {
            let up = rng.unit() < 0.55
            marketEvent = (up ? 1 : -1) * (0.018 + 0.02 * rng.unit())
            market += marketEvent
        }

        // each business area has its own mood
        var sectorMood: [Sector: Double] = [:]
        for s in Sector.allCases { sectorMood[s] = 0.006 * rng.normal() }

        var stockReturns: [Double] = []
        for (i, c) in Market.stocks.enumerated() {
            let prev = closes[c.ticker]![d - 1]
            var p = MoveParts()
            p.market = c.beta * market
            p.sector = sectorMood[c.sector] ?? 0
            p.own = c.vol * 0.8 * rng.normal()

            // keep prices near the company's long-run path, so nothing runs off to zero or the moon
            let trend = c.startPrice * exp(c.drift * Double(d))
            let pull = -0.012 * log(prev / trend)
            p.own += pull

            let roll = rng.unit()
            let pickA = rng.pick(2)
            let size = 0.6 + rng.unit()
            if isResultsDay(c, d) {
                let beat = rng.unit() < 0.55
                p.event = (beat ? 1 : -1) * c.vol * 2.4 * size
                let t = beat ? NewsBook.earningsBeat : NewsBook.earningsMiss
                todays.append(item(d, c, beat ? .earningsBeat : .earningsMiss, t, 0))
            } else if roll < 0.045 {
                let good = rng.unit() < 0.53
                p.event = (good ? 1 : -1) * c.vol * 2.2 * size
                let book = good ? NewsBook.good(c.sector) : NewsBook.bad(c.sector)
                if !book.isEmpty { todays.append(item(d, c, good ? .good : .bad, book[pickA % book.count], 0)) }
            }
            _ = i
            let r = max(-0.35, min(0.35, p.total))
            closes[c.ticker]!.append(prev * exp(r))
            parts[c.ticker]!.append(p)
            stockReturns.append(r)
        }

        // fill in each story's real move now we know it
        todays = todays.map { n in
            guard let t = n.ticker else { return n }
            let s = closes[t]!
            return NewsItem(day: n.day, ticker: t, kind: n.kind, title: n.title, why: n.why, move: s[d] / s[d - 1] - 1)
        }

        // the index fund: an equal slice of every company
        let avgLog = stockReturns.reduce(0, +) / Double(max(1, stockReturns.count))
        let avg = exp(avgLog) - 1
        closes[Market.index.ticker]!.append(closes[Market.index.ticker]![d - 1] * (1 + avg))
        parts[Market.index.ticker]!.append(MoveParts(market: avg))
        marketMove.append(avg)
        if marketEvent != 0 {
            let t = marketEvent > 0 ? NewsBook.marketUp : NewsBook.marketDown
            todays.append(NewsItem(day: d, ticker: nil, kind: marketEvent > 0 ? .marketUp : .marketDown, title: t.0, why: t.1, move: avg))
        }

        // safe saver: steady interest, never down
        let daily = pow(1 + Market.saverYearly, 1.0 / 365) - 1
        closes[Market.saver.ticker]!.append(closes[Market.saver.ticker]![d - 1] * (1 + daily))
        parts[Market.saver.ticker]!.append(MoveParts(own: daily))

        // dividends and tomorrow's results
        for c in Market.stocks {
            if isDividendDay(c, d) { todays.append(item(d, c, .dividend, NewsBook.dividend, 0)) }
            if isResultsDay(c, d + 1) { todays.append(item(d, c, .earningsSoon, NewsBook.earningsSoon, 0)) }
        }
        stories.append(todays)
    }

    private func item(_ d: Int, _ c: Company, _ k: NewsKind, _ t: (T, T), _ move: Double) -> NewsItem {
        NewsItem(day: d, ticker: c.ticker, kind: k,
                 title: T(t.0.en.filled(["name": c.name.en]), t.0.ar.filled(["name": c.name.ar])),
                 why: T(t.1.en.filled(["name": c.name.en]), t.1.ar.filled(["name": c.name.ar])),
                 move: move)
    }
}

extension String {
    func filled(_ pairs: [String: String]) -> String {
        var s = self
        for (k, v) in pairs { s = s.replacingOccurrences(of: "{\(k)}", with: v) }
        return s
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { i >= 0 && i < count ? self[i] : nil }
}
