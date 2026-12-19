import Foundation

enum Appearance: String, Codable, CaseIterable { case system, light, dark }

enum TradeSide: String, Codable { case buy, sell }

/// Why a kid made a trade: Nami asks every time, to build the habit of thinking first.
enum TradeReason: String, Codable, CaseIterable, Identifiable {
    case likeCompany, news, chart, diversify, longTerm, takeProfit, cutLoss, needCash, guess
    var id: String { rawValue }
    var text: T {
        switch self {
        case .likeCompany: T("I like the company", "تعجبني الشركة")
        case .news: T("Because of the news", "بسبب الأخبار")
        case .chart: T("The chart looks good", "الرسم يبدو جيدًا")
        case .diversify: T("To spread my money", "لتوزيع مالي")
        case .longTerm: T("For the long term", "للمدى الطويل")
        case .takeProfit: T("Take my profit", "أخذ ربحي")
        case .cutLoss: T("Stop losing more", "إيقاف المزيد من الخسارة")
        case .needCash: T("I want more cash", "أريد نقدًا أكثر")
        case .guess: T("Just a guess", "مجرد تخمين")
        }
    }
    var symbol: String {
        switch self {
        case .likeCompany: "heart.fill"
        case .news: "newspaper.fill"
        case .chart: "chart.xyaxis.line"
        case .diversify: "square.grid.3x3.fill"
        case .longTerm: "hourglass"
        case .takeProfit: "checkmark.seal.fill"
        case .cutLoss: "hand.raised.fill"
        case .needCash: "banknote.fill"
        case .guess: "dice.fill"
        }
    }
    static var forBuy: [TradeReason] { [.likeCompany, .news, .chart, .diversify, .longTerm, .guess] }
    static var forSell: [TradeReason] { [.takeProfit, .cutLoss, .needCash, .diversify, .news, .guess] }
}

struct Trade: Codable, Identifiable, Hashable {
    var id = UUID()
    let day: Int
    let ticker: String
    let side: TradeSide
    let shares: Double
    let price: Double
    var reason: TradeReason?
    var note: String?
    var date = Date()
    var amount: Double { shares * price }
}

/// Practice money earned by learning (chapter rewards, homework).
struct Bonus: Codable, Identifiable, Hashable {
    var id = UUID()
    let day: Int
    let amount: Double
    let titleEN: String
    let titleAR: String
    var title: T { T(titleEN, titleAR) }
}

struct Prediction: Codable, Identifiable, Hashable {
    var id: String { "\(day)-\(ticker)" }
    let day: Int
    let ticker: String
    let up: Bool
}

struct LessonResult: Codable, Hashable {
    let correct: Int
    let total: Int
    let xp: Int
    let day: Int
    var perfect: Bool { correct == total }
}

struct Profile: Codable, Hashable {
    var name = ""
    var emoji = "🦊"
    var color = 0
    var age = 13
}

struct AppSettings: Codable, Hashable {
    var lang: Lang = Lang.deviceDefault
    var appearance: Appearance = .system
    var dailyGoal = 20
    var notify = true
    var notifyHour = 7
    var notifyMinute = 30
    var haptics = true
    var showTips = true
}

struct ClassInfo: Codable, Hashable {
    var code: String
    var name: String
    var teacher: String
    var joinedDay: Int
}

/// Everything Nami remembers. Kept as one JSON file on the device; nothing is sent anywhere.
struct AppState: Codable {
    var version = 1
    var onboarded = false
    var profile = Profile()
    var settings = AppSettings()
    var startDay = 0

    var trades: [Trade] = []
    var bonuses: [Bonus] = []
    var predictions: [Prediction] = []

    var lessons: [String: LessonResult] = [:]
    var xpByDay: [Int: Int] = [:]
    var totalXP = 0
    var streak = 0
    var bestStreak = 0
    var lastLearnDay = -1
    var freezes = 0
    var freezeUsedDays: [Int] = []

    var checkins: [Int] = []          // market days the morning brief was opened
    var quizDays: [Int] = []          // daily quiz done
    var sawLongChart = false
    var watchlist: [String] = ["PXL", "SNK"]

    var badges: [String: Date] = [:]
    var homeworkStart: [Int: Int] = [:]   // chapter → market day the homework began
    var homeworkDone: [Int: Int] = [:]    // chapter → day finished
    var classInfo: ClassInfo?
    var lastSeenDay = 0
}
