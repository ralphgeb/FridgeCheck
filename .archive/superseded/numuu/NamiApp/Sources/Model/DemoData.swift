import Foundation

/// A believable six-week-old account, for screenshots and the App Store preview (launch with
/// `-namiDemo`). Never saved over the real one.
enum DemoData {
    static func state(today: Int) -> AppState {
        let arabic = ProcessInfo.processInfo.arguments.contains("ar")
        var s = AppState()
        s.onboarded = true
        s.profile = Profile(name: arabic ? "لينا" : "Lina", emoji: "🦊", color: 0, age: 14)
        s.settings.lang = arabic ? .ar : .en
        let start = today - 45
        s.startDay = start
        let m = MarketEngine.shared
        m.ensure(today + 1)

        func trade(_ d: Int, _ t: String, _ side: TradeSide, amount: Double? = nil, shares: Double? = nil, _ r: TradeReason) {
            let p = m.price(t, start + d)
            let n = shares ?? (amount ?? 0) / p
            s.trades.append(Trade(day: start + d, ticker: t, side: side, shares: n, price: p, reason: r,
                                  date: m.opening(of: start + d).addingTimeInterval(Double(s.trades.count) * 60 + 3600)))
        }
        trade(1, "PXL", .buy, amount: 2000, .likeCompany)
        trade(1, "SNK", .buy, amount: 1500, .longTerm)
        trade(4, "CLD", .buy, amount: 1500, .news)
        trade(12, "SUN", .buy, amount: 1000, .diversify)
        trade(14, "FRB", .buy, amount: 900, .diversify)
        let pxlShares = 2000 / m.price("PXL", start + 1)
        trade(22, "PXL", .sell, shares: pxlShares * 0.4, .takeProfit)
        trade(23, "SAFE", .buy, amount: 800, .longTerm)
        trade(31, "VLT", .buy, amount: 600, .guess)
        trade(38, "MDX", .buy, amount: 700, .chart)

        let lessonIDs = ["1.1", "1.2", "1.3", "1.4", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "3.3", "3.4", "4.1", "4.2"]
        for (i, id) in lessonIDs.enumerated() {
            let l = Curriculum.lesson(id)
            let total = l?.questionCount ?? 3
            let correct = i % 3 == 1 ? total - 1 : total
            s.lessons[id] = LessonResult(correct: correct, total: total, xp: 20, day: start + i * 3)
        }
        s.bonuses = [
            Bonus(day: start + 2, amount: 1000, titleEN: "Chapter 1 reward: What's a stock?", titleAR: "مكافأة الفصل ١: ما هو السهم؟"),
            Bonus(day: start + 6, amount: 500, titleEN: "Homework done: First steps in the market", titleAR: "أنجزت الواجب: خطواتك الأولى في السوق"),
            Bonus(day: start + 21, amount: 1000, titleEN: "Chapter 2 reward: Reading charts", titleAR: "مكافأة الفصل ٢: قراءة الرسوم البيانية"),
            Bonus(day: start + 27, amount: 500, titleEN: "Homework done: Chart detective", titleAR: "أنجزت الواجب: محقق الرسوم"),
            Bonus(day: start + 33, amount: 1000, titleEN: "Chapter 3 reward: Risk and reward", titleAR: "مكافأة الفصل ٣: المخاطرة والعائد"),
        ]
        s.homeworkStart = [1: start + 2, 2: start + 21, 3: start + 33]
        s.homeworkDone = [1: start + 6, 2: start + 27]

        for d in stride(from: start + 2, to: today - 1, by: 2) {
            s.predictions.append(Prediction(day: d, ticker: Market.stocks[(d * 7) % 10].ticker, up: d % 3 != 0))
        }
        s.checkins = Array(start...today - 1).filter { $0 % 5 != 3 }
        s.quizDays = Array((today - 9)...(today - 1))
        for i in 0..<14 { s.xpByDay[today - i] = [12, 35, 20, 25, 40, 22, 18, 30, 20, 26, 21, 33, 20, 24][i] }
        s.totalXP = 760
        s.streak = 12
        s.bestStreak = 15
        s.lastLearnDay = today
        s.freezes = 1
        s.sawLongChart = true
        s.watchlist = ["PXL", "VLT", "ORB"]
        for id in ["firstLesson", "firstTrade", "streak3", "streak7", "perfect", "inGreen", "diversified", "safetyNet", "earlyBird", "homework1", "quiz7", "classmate"] {
            s.badges[id] = m.opening(of: start + 10)
        }
        s.classInfo = ClassInfo(code: "NUMUU-8B", name: "8B Money Club", teacher: "Ms. Haddad", joinedDay: start + 3)
        s.lastSeenDay = today
        return s
    }
}
