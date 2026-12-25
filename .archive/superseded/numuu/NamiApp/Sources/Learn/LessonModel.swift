import SwiftUI

enum Trend { case up, down, flat, zigzag, wild, calm, dip, crash }

/// The pictures that sit on lesson cards.
enum Visual {
    case icon(String, Color)
    case pizza(slices: Int, owned: Int)
    case line(Trend)
    case compare                     // calm line vs wild line
    case percent(from: Double, to: Double)
    case seesaw(buyers: Int, sellers: Int)
    case coins
    case news(T)
    case candle(up: Bool)
    case baskets(one: Bool)
    case growth(rate: Double, years: Int)
    case axes
    case donut([Double])
    case morning                     // the daily loop: news, decide, see
    case twoSavers                   // starts early vs starts late
}

enum Card {
    case info(title: T, body: T, visual: Visual?)
    case choice(question: T, options: [T], answer: Int, explain: T, visual: Visual?)
    case truth(statement: T, isTrue: Bool, explain: T, visual: Visual?)

    var isQuestion: Bool { if case .info = self { return false } else { return true } }
}

struct Lesson: Identifiable {
    let id: String
    let title: T
    let symbol: String
    let cards: [Card]
    var questionCount: Int { cards.filter(\.isQuestion).count }
}

/// Homework happens in the market over real mornings: things you do, not answers you tap.
enum Goal: Hashable {
    case trades(Int)                 // make n trades
    case reasons(Int)                // write why for n trades
    case checkins(Int)               // open the morning brief on n different days
    case predictions(Int)            // make n predictions
    case correctPredictions(Int)
    case longChart                   // look at a 1-year chart
    case holdDays(Int)               // keep one investment for n market days
    case cashAtLeast(Double)         // keep at least this share in cash
    case sectors(Int)                // own n different business areas at once
    case own(String)                 // own this ticker
    case dividend                    // receive a dividend
    case maxWeight(Double)           // no single holding above this share
    case holdings(Int)               // own at least n things
    case lessonsReviewed(Int)        // do n daily quizzes

    var text: T {
        switch self {
        case .trades(let n): T("Make \(n) trade\(n == 1 ? "" : "s")", n == 1 ? "نفّذ صفقة واحدة" : "نفّذ \(n) صفقات")
        case .reasons(let n): T("Write why for \(n) trade\(n == 1 ? "" : "s")", "اكتب سبب \(n) \(n == 1 ? "صفقة" : "صفقات")")
        case .checkins(let n): T("Read the morning brief on \(n) different days", "اقرأ موجز الصباح في \(n) أيام مختلفة")
        case .predictions(let n): T("Make \(n) up-or-down predictions", "قدّم \(n) توقعات صعود أو هبوط")
        case .correctPredictions(let n): T("Get \(n) predictions right", "أصب في \(n) توقعات")
        case .longChart: T("Look at a company's 1-year chart", "اطّلع على رسم سنة كاملة لشركة")
        case .holdDays(let n): T("Keep one investment for \(n) market days", "احتفظ باستثمار واحد \(n) أيام تداول")
        case .cashAtLeast(let p): T("Keep at least \(Int(p * 100))% in cash", "احتفظ بنسبة \(Int(p * 100))٪ على الأقل نقدًا")
        case .sectors(let n): T("Own \(n) different business areas at once", "امتلك \(n) مجالات عمل مختلفة في الوقت نفسه")
        case .own(let t): T("Own some \(Market.company(t)?.name.en ?? t)", "امتلك جزءًا من \(Market.company(t)?.name.ar ?? t)")
        case .dividend: T("Receive a dividend", "احصل على توزيعات أرباح")
        case .maxWeight(let p): T("No single investment above \(Int(p * 100))%", "لا يزيد أي استثمار عن \(Int(p * 100))٪")
        case .holdings(let n): T("Own at least \(n) different investments", "امتلك \(n) استثمارات مختلفة على الأقل")
        case .lessonsReviewed(let n): T("Do the daily quiz \(n) times", "حلّ الاختبار اليومي \(n) مرات")
        }
    }
}

struct Homework {
    let title: T
    let brief: T
    let goals: [Goal]
    let reward: Double
}

struct Chapter: Identifiable {
    let id: Int
    let title: T
    let tagline: T
    let symbol: String
    let color: Color
    let lessons: [Lesson]
    let homework: Homework
    let unlocks: T?
}

// Short builders so the curriculum reads like a script.
func info(_ title: T, _ body: T, _ v: Visual? = nil) -> Card { .info(title: title, body: body, visual: v) }
func choice(_ q: T, _ options: [T], _ answer: Int, _ explain: T, _ v: Visual? = nil) -> Card {
    .choice(question: q, options: options, answer: answer, explain: explain, visual: v)
}
func truth(_ s: T, _ isTrue: Bool, _ explain: T, _ v: Visual? = nil) -> Card {
    .truth(statement: s, isTrue: isTrue, explain: explain, visual: v)
}
