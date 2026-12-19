import Foundation

enum NewsKind: String, Codable {
    case good, bad, earningsBeat, earningsMiss, earningsSoon, marketUp, marketDown, dividend
    case withMarket, withSector, wiggle
}

/// One story from the morning brief, already filled in for a company.
struct NewsItem: Identifiable, Hashable {
    let day: Int
    let ticker: String?        // nil = the whole market
    let kind: NewsKind
    let title: T
    let why: T
    let move: Double           // that day's change for the company (or the market)
    var id: String { "\(day)-\(ticker ?? "MKT")-\(kind.rawValue)" }

    var isBig: Bool { abs(move) >= 0.03 || kind == .marketUp || kind == .marketDown }
}

/// The stories behind price moves. Each sector has its own good and bad news, so a games company
/// never "recalls a snack". `{name}` becomes the company's name.
enum NewsBook {
    static func good(_ s: Sector) -> [(T, T)] {
        switch s {
        case .games: [
            (T("{name}'s new game tops the download charts", "لعبة {name} الجديدة تتصدّر قوائم التنزيل"),
             T("More players means more sales. Investors expect bigger profits, so they pay more for each share.", "لاعبون أكثر يعني مبيعات أكثر. المستثمرون يتوقعون أرباحًا أكبر، فيدفعون أكثر مقابل كل سهم.")),
            (T("{name} hits a record number of daily players", "{name} تحقق رقمًا قياسيًا في عدد اللاعبين اليومي"),
             T("Lots of daily players buy lots of in-game items. That's money coming in.", "اللاعبون اليوميون الكثيرون يشترون عناصر كثيرة داخل اللعبة. هذا دخل للشركة.")),
        ]
        case .snacks: [
            (T("{name}'s new flavour goes viral online", "النكهة الجديدة من {name} تنتشر على الإنترنت"),
             T("Viral means lots of people want it. More sales expected, so buyers pushed the price up.", "الانتشار يعني أن كثيرين يريدونها. مبيعات أكثر متوقعة، فدفع المشترون السعر للأعلى.")),
            (T("{name} gets its snacks into 2,000 more shops", "منتجات {name} تدخل ٢٠٠٠ متجر إضافي"),
             T("More shelves means more snacks sold every day.", "رفوف أكثر تعني وجبات تُباع أكثر كل يوم.")),
        ]
        case .transport: [
            (T("{name} launches scooters in 20 new cities", "{name} تطلق سكوتراتها في ٢٠ مدينة جديدة"),
             T("New cities mean more rides, and more rides mean more money later.", "مدن جديدة تعني رحلات أكثر، ورحلات أكثر تعني أموالًا أكثر لاحقًا.")),
            (T("{name} makes a profit for the first time", "{name} تحقق ربحًا لأول مرة"),
             T("A young company finally earning more than it spends is a big deal for investors.", "شركة شابة تكسب أخيرًا أكثر مما تنفق، وهذا أمر كبير للمستثمرين.")),
        ]
        case .tech: [
            (T("{name} signs a giant deal with a game studio", "{name} توقّع صفقة ضخمة مع استوديو ألعاب"),
             T("A big customer paying every month makes future income more certain.", "عميل كبير يدفع كل شهر يجعل الدخل المستقبلي أكثر ثباتًا.")),
            (T("{name} unveils a faster, cheaper cloud", "{name} تكشف عن سحابة أسرع وأرخص"),
             T("A better product can win customers from rivals.", "المنتج الأفضل قد يجذب العملاء من المنافسين.")),
        ]
        case .energy: [
            (T("Sunny weeks: {name} makes record solar power", "أسابيع مشمسة: {name} تنتج كمية قياسية من الطاقة الشمسية"),
             T("More sunshine, more electricity to sell.", "شمس أكثر، كهرباء أكثر للبيع.")),
            (T("A big city picks {name} for its clean power", "مدينة كبيرة تختار {name} لتزويدها بالطاقة النظيفة"),
             T("Long contracts mean steady money for years.", "العقود الطويلة تعني دخلًا ثابتًا لسنوات.")),
        ]
        case .fashion: [
            (T("{name}'s limited sneaker sells out in 4 minutes", "حذاء {name} المحدود ينفد خلال ٤ دقائق"),
             T("When products sell out, investors think demand is strong.", "عندما تنفد المنتجات، يرى المستثمرون أن الطلب قوي.")),
            (T("A famous footballer signs with {name}", "لاعب كرة قدم مشهور يوقّع مع {name}"),
             T("Stars wearing the brand can make lots of fans buy it.", "النجوم الذين يرتدون العلامة يجعلون معجبين كثيرين يشترونها.")),
        ]
        case .music: [
            (T("{name} signs the year's biggest pop star", "{name} توقّع مع أشهر نجم بوب هذا العام"),
             T("Exclusive songs can bring in new subscribers.", "الأغاني الحصرية تجذب مشتركين جددًا.")),
            (T("{name} passes 100 million subscribers", "{name} تتخطى ١٠٠ مليون مشترك"),
             T("More subscribers paying every month means more steady income.", "مشتركون أكثر يدفعون كل شهر يعني دخلًا ثابتًا أكثر.")),
        ]
        case .health: [
            (T("{name}'s new medicine passes a key test", "دواء {name} الجديد ينجح في اختبار مهم"),
             T("If the medicine is approved, the company can sell it for years.", "إذا تمت الموافقة على الدواء، تستطيع الشركة بيعه لسنوات.")),
            (T("Hospitals order more of {name}'s flu medicine", "المستشفيات تطلب المزيد من دواء الإنفلونزا من {name}"),
             T("Bigger orders, bigger sales.", "طلبات أكبر، مبيعات أكبر.")),
        ]
        case .space: [
            (T("{name}'s rocket lands perfectly 🚀", "صاروخ {name} يهبط بنجاح تام 🚀"),
             T("A successful test brings the company closer to selling trips. Investors got excited.", "نجاح الاختبار يقرّب الشركة من بيع الرحلات. تحمّس المستثمرون.")),
            (T("{name} wins a satellite contract", "{name} تفوز بعقد لإطلاق أقمار صناعية"),
             T("Real customers paying real money now, not just one day.", "عملاء حقيقيون يدفعون أموالًا حقيقية الآن، وليس يومًا ما فقط.")),
        ]
        case .shops: [
            (T("{name} opens 15 new stores", "{name} تفتتح ١٥ متجرًا جديدًا"),
             T("More stores, more shoppers, more sales.", "متاجر أكثر، متسوقون أكثر، مبيعات أكثر.")),
            (T("{name}'s app makes online shopping a hit", "تطبيق {name} يجعل التسوق عبر الإنترنت ناجحًا"),
             T("New ways to sell can grow a steady business.", "طرق البيع الجديدة تُنمّي الأعمال الثابتة.")),
        ]
        case .fund, .savings: []
        }
    }

    static func bad(_ s: Sector) -> [(T, T)] {
        switch s {
        case .games: [
            (T("{name}'s big game launch is delayed", "تأجيل إطلاق لعبة {name} الكبيرة"),
             T("A delay pushes sales further away. Some investors sold and the price slipped.", "التأجيل يُبعد المبيعات. باع بعض المستثمرين فانخفض السعر.")),
            (T("Players complain about {name}'s new update", "اللاعبون يشتكون من تحديث {name} الجديد"),
             T("Unhappy players might stop playing and spending.", "اللاعبون غير الراضين قد يتوقفون عن اللعب والإنفاق.")),
        ]
        case .snacks: [
            (T("{name} recalls a snack over a packaging mix-up", "{name} تسحب منتجًا بسبب خطأ في التغليف"),
             T("Recalls cost money and hurt trust, so investors sold.", "سحب المنتجات يكلّف مالًا ويضرّ بالثقة، فباع المستثمرون.")),
            (T("Sugar prices rise, squeezing {name}", "ارتفاع أسعار السكر يضغط على {name}"),
             T("If ingredients cost more, each snack earns less profit.", "إذا ارتفعت تكلفة المكوّنات، يقلّ ربح كل منتج.")),
        ]
        case .transport: [
            (T("{name} scooters break down in a cold snap", "سكوترات {name} تتعطّل في موجة برد"),
             T("Repairs cost money and riders get annoyed.", "التصليحات تكلّف مالًا والركّاب ينزعجون.")),
            (T("A city bans {name}'s scooters from its centre", "مدينة تمنع سكوترات {name} في وسطها"),
             T("Fewer places to ride means fewer rides to charge for.", "أماكن أقل للركوب تعني رحلات أقل.")),
        ]
        case .tech: [
            (T("{name}'s cloud goes down for 3 hours", "سحابة {name} تتعطّل لثلاث ساعات"),
             T("Customers may move to a rival if the service isn't reliable.", "قد ينتقل العملاء إلى منافس إذا لم تكن الخدمة موثوقة.")),
            (T("A rival cuts prices, pressuring {name}", "منافس يخفّض أسعاره ويضغط على {name}"),
             T("Competition can force a company to charge less and earn less.", "المنافسة قد تجبر الشركة على خفض أسعارها وأرباحها.")),
        ]
        case .energy: [
            (T("Cloudy weeks cut {name}'s power output", "أسابيع غائمة تقلّل إنتاج {name} من الكهرباء"),
             T("Less sun, less electricity to sell this season.", "شمس أقل، كهرباء أقل للبيع هذا الموسم.")),
            (T("{name}'s new solar farm runs over budget", "مزرعة {name} الشمسية الجديدة تتجاوز الميزانية"),
             T("Spending more than planned leaves less profit.", "الإنفاق أكثر من المخطط يترك ربحًا أقل.")),
        ]
        case .fashion: [
            (T("{name}'s new sneakers miss the trend", "أحذية {name} الجديدة لا تواكب الموضة"),
             T("If people don't want the product, shops sell less of it.", "إذا لم يرغب الناس بالمنتج، تبيع المتاجر كميات أقل.")),
            (T("{name} has too many shoes left in stock", "لدى {name} مخزون كبير من الأحذية غير المبيعة"),
             T("Unsold stock often has to be sold off cheaply.", "المخزون غير المبيع يُباع غالبًا بسعر رخيص.")),
        ]
        case .music: [
            (T("{name} loses subscribers after raising prices", "{name} تخسر مشتركين بعد رفع الأسعار"),
             T("Fewer subscribers means less money every month.", "مشتركون أقل يعني مالًا أقل كل شهر.")),
            (T("A top artist leaves {name}", "فنان مشهور يغادر {name}"),
             T("Fans might follow the artist to another app.", "قد يتبع المعجبون الفنان إلى تطبيق آخر.")),
        ]
        case .health: [
            (T("{name}'s medicine test is delayed", "تأجيل اختبار دواء {name}"),
             T("Delays mean waiting longer before any sales.", "التأجيل يعني انتظارًا أطول قبل أي مبيعات.")),
            (T("A rival's medicine beats {name}'s in a study", "دواء منافس يتفوّق على دواء {name} في دراسة"),
             T("Doctors might choose the rival's medicine instead.", "قد يختار الأطباء دواء المنافس بدلًا منه.")),
        ]
        case .space: [
            (T("{name}'s rocket test ends early", "اختبار صاروخ {name} ينتهي مبكرًا"),
             T("Failed tests cost money and time. Risky companies fall hard on bad news.", "فشل الاختبارات يكلّف مالًا ووقتًا. الشركات الخطرة تهبط بقوة مع الأخبار السيئة.")),
            (T("{name} needs to borrow more money", "{name} تحتاج إلى اقتراض المزيد من المال"),
             T("Borrowing a lot can be a sign the company is spending faster than it earns.", "الاقتراض الكثير قد يعني أن الشركة تنفق أسرع مما تكسب.")),
        ]
        case .shops: [
            (T("{name} cuts prices to compete with rivals", "{name} تخفّض أسعارها لمنافسة غيرها"),
             T("Lower prices can win shoppers, but each sale earns less.", "الأسعار المنخفضة تجذب المتسوقين، لكن كل عملية بيع تربح أقل.")),
            (T("Delivery costs rise for {name}", "ارتفاع تكاليف التوصيل على {name}"),
             T("Higher costs eat into profit.", "التكاليف الأعلى تأكل من الربح.")),
        ]
        case .fund, .savings: []
        }
    }

    static let earningsBeat = (T("{name} earned more than expected this quarter", "{name} ربحت أكثر من المتوقع هذا الربع"),
                               T("Every 3 months companies share results. When profit beats what investors guessed, the price often jumps.", "كل ٣ أشهر تعلن الشركات نتائجها. عندما يفوق الربح توقعات المستثمرين، يقفز السعر غالبًا."))
    static let earningsMiss = (T("{name}'s profit came in below expectations", "أرباح {name} جاءت أقل من المتوقع"),
                               T("Even a profit can disappoint if investors expected more. The price fell.", "حتى الربح قد يخيّب الآمال إذا توقّع المستثمرون أكثر. انخفض السعر."))
    static let earningsSoon = (T("{name} shares its results tomorrow", "{name} تعلن نتائجها غدًا"),
                               T("Results days often bring big moves, up or down. Nobody knows which way.", "أيام النتائج تجلب تحركات كبيرة غالبًا، صعودًا أو هبوطًا. لا أحد يعرف الاتجاه."))
    static let marketUp = (T("Whole market rises on good news about the economy", "السوق كله يرتفع بعد أخبار جيدة عن الاقتصاد"),
                           T("When the economy looks strong, people expect companies to earn more, so most stocks rose together.", "عندما يبدو الاقتصاد قويًا، يتوقع الناس أرباحًا أكبر للشركات، فارتفعت معظم الأسهم معًا."))
    static let marketDown = (T("Whole market dips on worries about the economy", "السوق كله ينخفض بسبب مخاوف بشأن الاقتصاد"),
                             T("When people worry, many sell at once and most prices fall together. It happens, and markets have always recovered over time.", "عندما يقلق الناس، يبيع كثيرون في وقت واحد فتنخفض معظم الأسعار معًا. هذا يحدث، والأسواق تعافت دائمًا مع الوقت."))
    static let dividend = (T("{name} paid its owners a dividend", "{name} وزّعت أرباحًا على مالكيها"),
                           T("A dividend is a slice of the profit paid in cash to everyone who owns shares.", "التوزيعات حصة من الربح تُدفع نقدًا لكل من يملك أسهمًا."))
    static let withMarket = (T("{name} moved with the whole market", "{name} تحرّكت مع السوق كله"),
                             T("No news about the company itself: most stocks went the same way today.", "لا أخبار عن الشركة نفسها: معظم الأسهم سارت في الاتجاه نفسه اليوم."))
    static let withSector = (T("{sector} companies moved together", "شركات {sector} تحرّكت معًا"),
                             T("Companies in the same business often rise and fall together.", "الشركات في المجال نفسه ترتفع وتنخفض معًا غالبًا."))
    static let moreBuyers = (T("More buyers than sellers for {name}", "مشترون أكثر من البائعين لـ{name}"),
                             T("No news today, but more people wanted to buy {name} than sell it, so the price went up. That's supply and demand.", "لا أخبار اليوم، لكن عدد من أرادوا شراء {name} فاق عدد البائعين، فارتفع السعر. هذا هو العرض والطلب."))
    static let moreSellers = (T("More sellers than buyers for {name}", "بائعون أكثر من المشترين لـ{name}"),
                              T("No news today, but more people wanted to sell {name} than buy it, so the price fell. Moves like this often fade.", "لا أخبار اليوم، لكن عدد من أرادوا بيع {name} فاق عدد المشترين، فانخفض السعر. تحركات كهذه تتلاشى غالبًا."))
    static let wiggle = (T("No big news for {name}", "لا أخبار كبيرة عن {name}"),
                         T("Prices wiggle a little every day as people buy and sell. Small moves are normal.", "الأسعار تتحرك قليلًا كل يوم مع البيع والشراء. التحركات الصغيرة طبيعية."))
}
