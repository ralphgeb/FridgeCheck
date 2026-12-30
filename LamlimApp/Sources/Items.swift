import SwiftUI

/// One kind of thing you can pick up: an emoji or one of Lamlim's own drawings (`CustomArt`).
struct ItemKind: Hashable {
    let id: String
    let name: String          // Arabic, shown in the "find" hints
    let emoji: String?        // nil → drawn by CustomArt
    init(_ id: String, _ name: String, _ emoji: String? = nil) { self.id = id; self.name = name; self.emoji = emoji }
}

enum Catalog {
    static let all: [ItemKind] = [
        // the big brother's room
        .init("ball", "كورة", "⚽"), .init("pad", "يد بلايستيشن", "🎮"), .init("headset", "سماعة", "🎧"),
        .init("sneaker", "حذاء رياضي", "👟"), .init("cap", "كاب", "🧢"), .init("trophy", "كأس", "🏆"),
        .init("phone", "جوال", "📱"), .init("popcorn", "فشار", "🍿"), .init("soda", "مشروب غازي", "🥤"),
        .init("racecar", "سيارة سباق", "🏎️"), .init("joystick", "جويستك", "🕹️"),
        .init("posterBall", "بوستر النجم"), .init("posterDrift", "بوستر الدرفت"), .init("baloot", "ورق بلوت"),
        .init("shemagh", "شماغ"),
        // the big sister's room
        .init("lipstick", "روج", "💄"), .init("bow", "فيونكة", "🎀"), .init("teddy", "دبدوب", "🧸"),
        .init("handbag", "شنطة", "👜"), .init("dress", "فستان", "👗"), .init("ring", "خاتم", "💍"),
        .init("unicorn", "يونيكورن", "🦄"), .init("heart", "قلب", "💖"), .init("mirror", "مراية", "🪞"),
        .init("flower", "وردة", "🌸"), .init("crown", "تاج", "👑"), .init("posterSinger", "بوستر المغنية"),
        .init("posterGamer", "بوستر الستريمر"), .init("oud", "عطر عود"), .init("nail", "مناكير", "💅"),
        // majlis
        .init("dallah", "دلّة"), .init("finjan", "فنجال"), .init("dates", "تمر"), .init("mabkhara", "مبخرة"),
        .init("maamoul", "معمول"), .init("istikana", "استكانة شاي"), .init("cushion", "مسند"),
        .init("teapot", "إبريق", "🫖"), .init("candle", "شمعة", "🕯️"), .init("fanous", "فانوس"),
        // kitchen
        .init("falafel", "فلافل", "🧆"), .init("shawarma", "شاورما", "🥙"), .init("bread", "خبز", "🫓"),
        .init("lemon", "ليمون", "🍋"), .init("garlic", "ثوم", "🧄"), .init("chili", "فلفل حار", "🌶️"),
        .init("tomato", "طماطم", "🍅"), .init("cucumber", "خيار", "🥒"), .init("honey", "عسل", "🍯"),
        .init("milk", "حليب", "🥛"), .init("rice", "رز", "🍚"), .init("chicken", "دجاج", "🍗"),
        .init("pan", "قدر", "🥘"), .init("watermelon", "بطيخ", "🍉"), .init("spices", "بهارات"),
        // Ramadan & Eid
        .init("moon", "هلال", "🌙"), .init("star", "نجمة", "⭐"), .init("gift", "هدية", "🎁"),
        .init("candy", "حلاو", "🍬"), .init("lolly", "مصاصة", "🍭"), .init("balloon", "بالون", "🎈"),
        .init("eidiya", "عيدية"), .init("choco", "شوكولاتة", "🍫"), .init("donut", "دونات", "🍩"),
        .init("fireworks", "ألعاب نارية", "🎆"),
        // desert camp (kashta)
        .init("tent", "خيمة", "⛺"), .init("wood", "حطب", "🪵"), .init("camel", "جمل", "🐪"),
        .init("compass", "بوصلة", "🧭"), .init("torch", "كشاف", "🔦"), .init("kite", "طيارة ورق", "🪁"),
        .init("telescope", "تلسكوب", "🔭"), .init("meat", "لحم", "🥩"), .init("juice", "عصير", "🧃"),
        .init("falcon", "صقر", "🦅"), .init("cactus", "صبار", "🌵"),
        // drift garage
        .init("car", "سيارة", "🚗"), .init("tyre", "كفر", "🛞"), .init("wrench", "مفتاح ربط", "🔧"),
        .init("bolt", "صامولة", "🔩"), .init("oil", "برميل زيت", "🛢️"), .init("flag", "علم السباق", "🏁"),
        .init("fuel", "بنزين", "⛽"), .init("glove", "قفاز", "🧤"), .init("helmet", "خوذة", "🪖"),
        .init("bike", "دباب", "🏍️"), .init("battery", "بطارية", "🔋"),
        // corniche beach
        .init("shell", "صدفة", "🐚"), .init("sandal", "نعال", "🩴"), .init("shades", "نظارة شمسية", "🕶️"),
        .init("bucket", "سطل", "🪣"), .init("crab", "قبقب", "🦀"), .init("fish", "سمكة", "🐠"),
        .init("icecream", "آيس كريم", "🍦"), .init("volley", "كورة طائرة", "🏐"), .init("buoy", "طوق نجاة", "🛟"),
        .init("coconut", "جوز هند", "🥥"), .init("umbrella", "شمسية", "⛱️"),
        // school
        .init("pencil", "قلم", "✏️"), .init("setsquare", "مثلث", "📐"), .init("ruler", "مسطرة", "📏"),
        .init("notebook", "دفتر", "📓"), .init("crayon", "ألوان", "🖍️"), .init("schoolbag", "شنطة مدرسة", "🎒"),
        .init("laptop", "لابتوب", "💻"), .init("abacus", "معداد", "🧮"), .init("clip", "مشبك", "📎"),
        .init("scissors", "مقص", "✂️"), .init("globe", "مجسم الأرض", "🌍"),
        // souq
        .init("basket", "سلة", "🧺"), .init("scarf", "وشاح", "🧣"), .init("gem", "جوهرة", "💎"),
        .init("coin", "عملة ذهب", "🪙"), .init("jar", "جرّة", "🏺"), .init("lamp", "قنديل", "🪔"),
        .init("olive", "زيتون", "🫒"), .init("grapes", "عنب", "🍇"), .init("thread", "خيط", "🧵"),
        .init("key", "مفتاح قديم", "🗝️"), .init("pomegranate", "رمان"),
    ]
    static let byID: [String: ItemKind] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    static func kind(_ id: String) -> ItemKind { byID[id] ?? all[0] }
}

/// The picture of an item, before it becomes a sticker.
struct ItemArt: View {
    let kind: ItemKind
    var body: some View {
        if let e = kind.emoji {
            Text(e).font(.system(size: 88)).minimumScaleFactor(0.5)
        } else {
            CustomArt(id: kind.id)
        }
    }
}
