import SwiftUI

/// Badges are for habits and skills; trophies are the big milestones on the shelf.
struct Badge: Identifiable {
    enum Kind { case badge, trophy }
    let id: String
    let kind: Kind
    let title: T
    let how: T
    let symbol: String
    let color: Color
}

enum Badges {
    static let all: [Badge] = [
        Badge(id: "firstLesson", kind: .badge, title: T("First step", "الخطوة الأولى"), how: T("Finish your first lesson", "أنهِ درسك الأول"), symbol: "shoeprints.fill", color: Theme.violet),
        Badge(id: "firstTrade", kind: .badge, title: T("Market debut", "الظهور الأول"), how: T("Make your first trade", "نفّذ صفقتك الأولى"), symbol: "cart.fill", color: Theme.mint),
        Badge(id: "streak3", kind: .badge, title: T("On fire", "مشتعل"), how: T("Learn 3 days in a row", "تعلّم ٣ أيام متتالية"), symbol: "flame.fill", color: Theme.tangerine),
        Badge(id: "streak7", kind: .badge, title: T("Week warrior", "بطل الأسبوع"), how: T("Learn 7 days in a row", "تعلّم ٧ أيام متتالية"), symbol: "flame.circle.fill", color: Theme.coral),
        Badge(id: "streak30", kind: .badge, title: T("Unstoppable", "لا يمكن إيقافه"), how: T("Learn 30 days in a row", "تعلّم ٣٠ يومًا متتاليًا"), symbol: "bolt.heart.fill", color: Theme.pink),
        Badge(id: "perfect", kind: .badge, title: T("Sharp mind", "عقل حاد"), how: T("Get 5 lessons 100% right", "أجب صحيحًا ١٠٠٪ في ٥ دروس"), symbol: "brain.head.profile", color: Theme.sky),
        Badge(id: "thinker", kind: .badge, title: T("Thinker", "المفكّر"), how: T("Write a reason for 10 trades", "اكتب سببًا لـ١٠ صفقات"), symbol: "lightbulb.fill", color: Theme.sun),
        Badge(id: "inGreen", kind: .badge, title: T("In the green", "في المنطقة الخضراء"), how: T("Sell something for a profit", "بِع شيئًا بربح"), symbol: "arrow.up.right.circle.fill", color: Theme.up),
        Badge(id: "diversified", kind: .badge, title: T("Basket builder", "باني السلال"), how: T("Own 4 business areas at once", "امتلك ٤ مجالات عمل في وقت واحد"), symbol: "square.grid.2x2.fill", color: Theme.mint),
        Badge(id: "wholeMarket", kind: .badge, title: T("Whole market", "السوق كله"), how: T("Own the Numuu 10 Index", "امتلك مؤشر «نُمُوّ ١٠»"), symbol: "square.grid.3x3.fill", color: Theme.grape),
        Badge(id: "safetyNet", kind: .badge, title: T("Safety net", "شبكة الأمان"), how: T("Put money in Safe Saver", "ضع مالًا في الحصّالة الآمنة"), symbol: "lock.shield.fill", color: Color(hex: 0x8A94A6)),
        Badge(id: "dividend", kind: .badge, title: T("Paid to wait", "مكافأة الانتظار"), how: T("Receive a dividend", "احصل على توزيعات أرباح"), symbol: "gift.fill", color: Theme.teal),
        Badge(id: "patient", kind: .badge, title: T("Patient planter", "الزارع الصبور"), how: T("Hold one investment for 30 market days", "احتفظ باستثمار ٣٠ يوم تداول"), symbol: "leaf.fill", color: Theme.lime),
        Badge(id: "predictor", kind: .badge, title: T("Fortune teller", "قارئ المستقبل"), how: T("Get 5 predictions right", "أصب في ٥ توقعات"), symbol: "sparkles", color: Theme.indigo),
        Badge(id: "comeback", kind: .badge, title: T("Comeback kid", "العائد بقوة"), how: T("Climb back above your start after a dip", "عُد فوق نقطة البداية بعد هبوط"), symbol: "arrow.uturn.up.circle.fill", color: Theme.sky),
        Badge(id: "earlyBird", kind: .badge, title: T("Early bird", "الطائر المبكر"), how: T("Read the morning brief before 8:00", "اقرأ موجز الصباح قبل الثامنة"), symbol: "sunrise.fill", color: Theme.sun),
        Badge(id: "quiz7", kind: .badge, title: T("Quiz whiz", "نجم الاختبارات"), how: T("Do 7 daily quizzes", "حلّ ٧ اختبارات يومية"), symbol: "questionmark.bubble.fill", color: Theme.violet),
        Badge(id: "classmate", kind: .badge, title: T("Classmate", "زميل الصف"), how: T("Join a class", "انضم إلى صف"), symbol: "person.3.fill", color: Theme.indigo),

        Badge(id: "homework1", kind: .trophy, title: T("First homework", "أول واجب"), how: T("Finish any chapter's homework", "أنهِ واجب أي فصل"), symbol: "backpack.fill", color: Theme.coral),
        Badge(id: "halfway", kind: .trophy, title: T("Halfway hero", "بطل منتصف الطريق"), how: T("Finish 4 chapters", "أنهِ ٤ فصول"), symbol: "flag.fill", color: Theme.sky),
        Badge(id: "graduate", kind: .trophy, title: T("Numuu graduate", "خرّيج نُمُوّ"), how: T("Finish all 8 chapters", "أنهِ الفصول الثمانية كلها"), symbol: "graduationcap.fill", color: Theme.sun),
        Badge(id: "xp1000", kind: .trophy, title: T("1,000 XP", "١٠٠٠ نقطة خبرة"), how: T("Earn 1,000 XP", "اجمع ١٠٠٠ نقطة خبرة"), symbol: "star.circle.fill", color: Theme.violet),
        Badge(id: "return5", kind: .trophy, title: T("Bronze investor", "المستثمر البرونزي"), how: T("Grow your portfolio 5%", "نمِّ محفظتك ٥٪"), symbol: "medal.fill", color: Color(hex: 0xCD7F32)),
        Badge(id: "return15", kind: .trophy, title: T("Silver investor", "المستثمر الفضي"), how: T("Grow your portfolio 15%", "نمِّ محفظتك ١٥٪"), symbol: "medal.fill", color: Color(hex: 0xA8B3C7)),
        Badge(id: "return30", kind: .trophy, title: T("Gold investor", "المستثمر الذهبي"), how: T("Grow your portfolio 30%", "نمِّ محفظتك ٣٠٪"), symbol: "medal.fill", color: Theme.sun),
        Badge(id: "beatIndex", kind: .trophy, title: T("Index beater", "متفوق على المؤشر"), how: T("Beat the Numuu 10 over 20+ market days", "تفوّق على «نُمُوّ ١٠» خلال ٢٠ يوم تداول أو أكثر"), symbol: "trophy.fill", color: Theme.mint),
    ]

    static func badge(_ id: String) -> Badge? { all.first { $0.id == id } }
}

/// Levels, from Rookie to Mogul.
enum Levels {
    static let titles: [T] = [
        T("Rookie", "مبتدئ"), T("Saver", "مدّخر"), T("Trader", "متداول"), T("Analyst", "محلّل"),
        T("Strategist", "استراتيجي"), T("Fund manager", "مدير صندوق"), T("Market pro", "محترف السوق"), T("Mogul", "قطب المال"),
    ]

    /// XP needed to reach level n (1-based): 0, 100, 250, 450, 700, …
    static func threshold(_ level: Int) -> Int {
        guard level > 1 else { return 0 }
        return (1..<level).reduce(0) { $0 + 50 + 50 * $1 }
    }

    static func level(for xp: Int) -> Int {
        var l = 1
        while threshold(l + 1) <= xp { l += 1 }
        return l
    }

    static func title(_ level: Int) -> T { titles[min(titles.count - 1, (level - 1) / 2)] }

    static func progress(_ xp: Int) -> (level: Int, into: Int, needed: Int) {
        let l = level(for: xp)
        let a = threshold(l), b = threshold(l + 1)
        return (l, xp - a, b - a)
    }
}
