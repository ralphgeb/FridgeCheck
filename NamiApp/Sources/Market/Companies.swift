import SwiftUI

enum Sector: String, Codable, CaseIterable, Identifiable {
    case games, snacks, transport, tech, energy, fashion, music, health, space, shops, fund, savings
    var id: String { rawValue }

    var name: T {
        switch self {
        case .games: T("Games", "الألعاب")
        case .snacks: T("Snacks", "الوجبات الخفيفة")
        case .transport: T("Transport", "النقل")
        case .tech: T("Tech", "التكنولوجيا")
        case .energy: T("Energy", "الطاقة")
        case .fashion: T("Fashion", "الأزياء")
        case .music: T("Music", "الموسيقى")
        case .health: T("Health", "الصحة")
        case .space: T("Space", "الفضاء")
        case .shops: T("Shops", "المتاجر")
        case .fund: T("Index fund", "صندوق مؤشر")
        case .savings: T("Savings", "الادخار")
        }
    }

    var symbol: String {
        switch self {
        case .games: "gamecontroller.fill"
        case .snacks: "takeoutbag.and.cup.and.straw.fill"
        case .transport: "scooter"
        case .tech: "cloud.fill"
        case .energy: "sun.max.fill"
        case .fashion: "shoeprints.fill"
        case .music: "music.note"
        case .health: "cross.case.fill"
        case .space: "airplane.departure"
        case .shops: "basket.fill"
        case .fund: "square.grid.3x3.fill"
        case .savings: "lock.shield.fill"
        }
    }

    var color: Color {
        switch self {
        case .games: Theme.violet
        case .snacks: Theme.tangerine
        case .transport: Theme.mint
        case .tech: Theme.sky
        case .energy: Theme.sun
        case .fashion: Theme.coral
        case .music: Theme.pink
        case .health: Theme.teal
        case .space: Theme.indigo
        case .shops: Theme.lime
        case .fund: Theme.grape
        case .savings: Color(hex: 0x8A94A6)
        }
    }
}

enum AssetKind: String, Codable { case stock, fund, savings }

/// A made-up company (or fund) in Nami's market. Real-feeling, never real.
struct Company: Identifiable, Hashable {
    let ticker: String
    let name: T
    let sector: Sector
    let kind: AssetKind
    let about: T
    let makes: T            // one line: how it makes money
    let startPrice: Double
    let vol: Double         // typical daily wiggle
    let beta: Double        // how much it follows the whole market
    let drift: Double       // long-run daily growth
    let dividendYield: Double
    let unlockChapter: Int? // finish this chapter to trade it
    var id: String { ticker }

    var symbol: String { sector.symbol }
    var color: Color { sector.color }

    /// 1 (calm) to 5 (wild), from how much it moves.
    var riskLevel: Int {
        switch vol {
        case ..<0.001: 1
        case ..<0.012: 2
        case ..<0.019: 3
        case ..<0.028: 4
        default: 5
        }
    }

    var riskName: T {
        switch riskLevel {
        case 1: T("No risk", "بلا مخاطرة")
        case 2: T("Calm", "هادئ")
        case 3: T("Medium", "متوسط")
        case 4: T("Bumpy", "متقلّب")
        default: T("Wild", "جامح")
        }
    }
}

enum Market {
    static let stocks: [Company] = [
        Company(ticker: "PXL", name: T("Pixel Forge", "بيكسل فورج"), sector: .games, kind: .stock,
                about: T("Makes video games for phones and consoles. Its hit game, Sky Racers, has 40 million players.",
                         "تصنع ألعاب فيديو للهواتف وأجهزة الألعاب. لعبتها الشهيرة «سباق السماء» يلعبها ٤٠ مليون لاعب."),
                makes: T("Sells games and in-game items.", "تبيع الألعاب والعناصر داخل اللعبة."),
                startPrice: 42, vol: 0.021, beta: 1.3, drift: 0.0004, dividendYield: 0, unlockChapter: nil),
        Company(ticker: "SNK", name: T("SnackWave", "سناك ويف"), sector: .snacks, kind: .stock,
                about: T("Makes crisps, juice and the famous Wave Bar. You'll find it in almost every school canteen.",
                         "تصنع رقائق البطاطا والعصائر ولوح «ويف» الشهير. تجدها في كل مقصف مدرسي تقريبًا."),
                makes: T("Sells snacks in shops everywhere.", "تبيع الوجبات الخفيفة في المتاجر في كل مكان."),
                startPrice: 18, vol: 0.010, beta: 0.6, drift: 0.0002, dividendYield: 0.025, unlockChapter: nil),
        Company(ticker: "CLD", name: T("Cloudnest", "كلاودنست"), sector: .tech, kind: .stock,
                about: T("Runs giant computers that store photos, games and apps for other companies.",
                         "تدير حواسيب عملاقة تحفظ الصور والألعاب والتطبيقات لشركات أخرى."),
                makes: T("Charges companies a monthly fee for space.", "تأخذ من الشركات رسومًا شهرية مقابل المساحة."),
                startPrice: 120, vol: 0.017, beta: 1.1, drift: 0.0004, dividendYield: 0, unlockChapter: nil),
        Company(ticker: "STR", name: T("Stride", "سترايد"), sector: .fashion, kind: .stock,
                about: T("Designs sneakers and sportswear. Its limited drops sell out in minutes.",
                         "تصمّم الأحذية الرياضية والملابس. إصداراتها المحدودة تنفد خلال دقائق."),
                makes: T("Sells shoes in shops and online.", "تبيع الأحذية في المتاجر وعبر الإنترنت."),
                startPrice: 55, vol: 0.015, beta: 1.0, drift: 0.0003, dividendYield: 0.012, unlockChapter: nil),
        Company(ticker: "TNE", name: T("Tunely", "تيونلي"), sector: .music, kind: .stock,
                about: T("A music streaming app with 90 million songs and a free plan with ads.",
                         "تطبيق بثّ موسيقى فيه ٩٠ مليون أغنية وخطة مجانية مع إعلانات."),
                makes: T("Monthly subscriptions and adverts.", "اشتراكات شهرية وإعلانات."),
                startPrice: 27, vol: 0.020, beta: 1.2, drift: 0.0003, dividendYield: 0, unlockChapter: nil),
        Company(ticker: "FRB", name: T("FreshBasket", "فريش باسكت"), sector: .shops, kind: .stock,
                about: T("A supermarket chain with 900 stores. People buy food whether times are good or bad.",
                         "سلسلة متاجر فيها ٩٠٠ فرع. الناس يشترون الطعام في الأوقات الجيدة والصعبة."),
                makes: T("Sells groceries, a little profit on each item.", "تبيع البقالة وتربح قليلًا من كل منتج."),
                startPrice: 24, vol: 0.009, beta: 0.5, drift: 0.0002, dividendYield: 0.032, unlockChapter: nil),
        Company(ticker: "SUN", name: T("SunPeak Energy", "صن بيك للطاقة"), sector: .energy, kind: .stock,
                about: T("Builds solar farms in the desert and sells clean electricity to cities.",
                         "تبني مزارع طاقة شمسية في الصحراء وتبيع الكهرباء النظيفة للمدن."),
                makes: T("Sells electricity.", "تبيع الكهرباء."),
                startPrice: 34, vol: 0.017, beta: 0.9, drift: 0.0003, dividendYield: 0.03, unlockChapter: 1),
        Company(ticker: "MDX", name: T("Medix Labs", "ميديكس لابز"), sector: .health, kind: .stock,
                about: T("Invents new medicines. Each one takes years of tests before it can be sold.",
                         "تخترع أدوية جديدة. كل دواء يحتاج سنوات من الاختبارات قبل بيعه."),
                makes: T("Sells medicines to hospitals and pharmacies.", "تبيع الأدوية للمستشفيات والصيدليات."),
                startPrice: 88, vol: 0.016, beta: 0.7, drift: 0.0003, dividendYield: 0.015, unlockChapter: 1),
        Company(ticker: "VLT", name: T("VoltRide", "فولت رايد"), sector: .transport, kind: .stock,
                about: T("Rents electric scooters you unlock with your phone. Young, fast-growing, and not making a profit yet.",
                         "تؤجّر سكوترات كهربائية تفتحها بهاتفك. شركة شابة تنمو بسرعة ولم تحقق ربحًا بعد."),
                makes: T("Charges per ride.", "تأخذ أجرة عن كل رحلة."),
                startPrice: 65, vol: 0.029, beta: 1.5, drift: 0.0005, dividendYield: 0, unlockChapter: 3),
        Company(ticker: "ORB", name: T("Orbit Aero", "أوربت إيرو"), sector: .space, kind: .stock,
                about: T("Wants to fly tourists to space. Exciting, risky, and its price can jump or crash.",
                         "تريد نقل السيّاح إلى الفضاء. مثيرة وخطيرة، وسعرها قد يقفز أو ينهار."),
                makes: T("Sells satellite launches; space trips come later.", "تبيع إطلاق الأقمار الصناعية؛ رحلات الفضاء لاحقًا."),
                startPrice: 15, vol: 0.034, beta: 1.6, drift: 0.0004, dividendYield: 0, unlockChapter: 3),
    ]

    static let index = Company(
        ticker: "N10", name: T("Numuu 10 Index", "مؤشر نُمُوّ ١٠"), sector: .fund, kind: .fund,
        about: T("One fund that owns a little of all 10 companies. When you buy it, you own the whole market at once.",
                 "صندوق واحد يملك جزءًا صغيرًا من الشركات العشر كلها. عندما تشتريه تملك السوق كله دفعة واحدة."),
        makes: T("Goes up and down with the whole market.", "يرتفع وينخفض مع السوق كله."),
        startPrice: 100, vol: 0.011, beta: 1, drift: 0, dividendYield: 0, unlockChapter: 4)

    static let saver = Company(
        ticker: "SAFE", name: T("Safe Saver", "الحصّالة الآمنة"), sector: .savings, kind: .savings,
        about: T("Like a savings account: it never falls and grows a steady 4% a year. Safe, but slow.",
                 "مثل حساب التوفير: لا ينخفض أبدًا وينمو ٤٪ سنويًا بثبات. آمن لكنه بطيء."),
        makes: T("Pays interest every day.", "يدفع فائدة كل يوم."),
        startPrice: 10, vol: 0, beta: 0, drift: 0, dividendYield: 0, unlockChapter: nil)

    static let all: [Company] = stocks + [index, saver]

    static func company(_ ticker: String) -> Company? { all.first { $0.ticker == ticker } }

    static let startingCash: Double = 10_000
    static let saverYearly: Double = 0.04
}
