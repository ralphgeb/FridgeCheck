import SwiftUI

struct CompanyRow: View {
    @EnvironmentObject var model: AppModel
    let company: Company
    var showSpark = true

    var body: some View {
        let m = MarketEngine.shared
        let unlocked = model.isUnlocked(company)
        HStack(spacing: 12) {
            IconTile(symbol: company.symbol, color: unlocked ? company.color : Theme.ink3, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(company.name.s).font(.h3).foregroundStyle(Theme.ink).lineLimit(1)
                HStack(spacing: 6) {
                    Text(company.ticker).font(.tiny).foregroundStyle(Theme.ink2)
                    if !unlocked, let ch = company.unlockChapter {
                        Label(tr("Chapter \(ch)", "الفصل \(ch)"), systemImage: "lock.fill").font(.tiny).foregroundStyle(Theme.ink3)
                    } else {
                        RiskDots(level: company.riskLevel, small: true)
                    }
                }
            }
            Spacer(minLength: 4)
            if showSpark {
                Sparkline(values: m.series(company.ticker, from: model.today - 30, to: model.today).map(\.price))
                    .frame(width: 60, height: 28)
                    .opacity(unlocked ? 1 : 0.35)
            }
            VStack(alignment: .trailing, spacing: 4) {
                Text(Fmt.price(model.price(company.ticker))).font(.rounded(16, .bold)).foregroundStyle(Theme.ink)
                ChangePill(change: model.change(company.ticker))
            }
            .frame(minWidth: 78, alignment: .trailing)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

struct RiskDots: View {
    let level: Int
    var small = false
    var body: some View {
        HStack(spacing: small ? 2 : 4) {
            ForEach(1...5, id: \.self) { i in
                Circle()
                    .fill(i <= level ? color : Theme.line)
                    .frame(width: small ? 5 : 9, height: small ? 5 : 9)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
    var color: Color { [Theme.mint, Theme.mint, Theme.sky, Theme.sun, Theme.tangerine, Theme.coral][min(level, 5)] }
}

struct BadgeMedal: View {
    let badge: Badge
    let earned: Bool
    var size: CGFloat = 72

    var body: some View {
        ZStack {
            if badge.kind == .trophy {
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .fill(earned ? AnyShapeStyle(Theme.gradient(badge.color)) : AnyShapeStyle(Theme.card2))
                    .rotationEffect(.degrees(45))
                    .frame(width: size * 0.78, height: size * 0.78)
            } else {
                Circle().fill(earned ? AnyShapeStyle(Theme.gradient(badge.color)) : AnyShapeStyle(Theme.card2))
                Circle().strokeBorder(.white.opacity(earned ? 0.5 : 0), lineWidth: size * 0.05).padding(size * 0.08)
            }
            Image(systemName: earned ? badge.symbol : "lock.fill")
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(earned ? .white : Theme.ink3)
        }
        .frame(width: size, height: size)
        .shadow(color: earned ? badge.color.opacity(0.4) : .clear, radius: size * 0.12, y: size * 0.06)
    }
}

/// One story in the morning brief.
struct NewsRow: View {
    @EnvironmentObject var model: AppModel
    let item: NewsItem
    var expanded = true

    var body: some View {
        let c = item.ticker.flatMap { Market.company($0) }
        HStack(alignment: .top, spacing: 12) {
            if let c {
                IconTile(symbol: c.symbol, color: c.color, size: 40)
            } else {
                IconTile(symbol: "globe.europe.africa.fill", color: Theme.indigo, size: 40)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(c?.name.s ?? tr("Whole market", "السوق كله")).font(.tiny).foregroundStyle(Theme.ink2)
                    kindChip
                    Spacer(minLength: 0)
                    if item.kind != .earningsSoon { ChangePill(change: item.move) }
                }
                Text(item.title.s).font(.rounded(16, .semibold)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                if expanded {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "lightbulb.fill").font(.system(size: 11)).foregroundStyle(Theme.sun).padding(.top, 2)
                        Text(item.why.s).font(.rounded(13)).foregroundStyle(Theme.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    @ViewBuilder var kindChip: some View {
        switch item.kind {
        case .earningsBeat, .earningsMiss: Chip(text: tr("Results", "نتائج"), color: Theme.pink)
        case .earningsSoon: Chip(text: tr("Tomorrow", "غدًا"), symbol: "clock.fill", color: Theme.sun)
        case .marketUp, .marketDown: Chip(text: tr("Big day", "يوم كبير"), color: Theme.indigo)
        case .dividend: Chip(text: tr("Dividend", "توزيعات"), color: Theme.teal)
        default: EmptyView()
        }
    }
}

struct StatTile: View {
    let value: String
    let label: String
    let symbol: String
    let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol).font(.system(size: 18, weight: .bold)).foregroundStyle(color)
            Text(value).font(.rounded(22, .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.small).foregroundStyle(Theme.ink2).lineLimit(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tint(color, 0.10), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// A short explainer that opens from an ⓘ next to a money word.
struct Glossary: Identifiable {
    let id: String
    let title: T
    let body: T

    static let risk = Glossary(id: "risk", title: T("Risk", "المخاطرة"),
        body: T("How much and how unpredictably the price moves. More dots = bigger swings, up and down.", "مقدار تحرك السعر ومدى صعوبة توقعه. نقاط أكثر = تأرجح أكبر صعودًا وهبوطًا."))
    static let dividend = Glossary(id: "dividend", title: T("Dividend", "توزيعات الأرباح"),
        body: T("Cash a company pays its owners from its profit, a few times a year. In Numuu it's paid on results day.", "نقد تدفعه الشركة لمالكيها من ربحها عدة مرات في السنة. في «نُمُوّ» يُدفع في يوم النتائج."))
    static let range = Glossary(id: "range", title: T("1-year range", "نطاق السنة"),
        body: T("The lowest and highest price over the past year. A wide range means a bumpy ride.", "أدنى وأعلى سعر خلال السنة الماضية. النطاق الواسع يعني رحلة متقلبة."))
    static let avgCost = Glossary(id: "avg", title: T("Average cost", "متوسط التكلفة"),
        body: T("What you paid per share on average. If the price is above it, you're up.", "ما دفعته لكل سهم في المتوسط. إذا كان السعر أعلى منه فأنت رابح."))
    static let index = Glossary(id: "index", title: T("Benchmark", "المقياس"),
        body: T("The dashed line is the Numuu 10 Index: what you'd have if you'd simply bought the whole market. Can your picks beat it?", "الخط المتقطع هو مؤشر «نُمُوّ ١٠»: ما كنت ستحصل عليه لو اشتريت السوق كله ببساطة. هل تتفوق اختياراتك عليه؟"))
    static let cash = Glossary(id: "cash", title: T("Cash", "النقد"),
        body: T("Money not invested yet. It doesn't grow, but it's ready when you spot a chance, and it never falls.", "مال لم يُستثمر بعد. لا ينمو، لكنه جاهز حين ترى فرصة، ولا ينخفض أبدًا."))
}

struct InfoButton: View {
    let item: Glossary
    @State private var show = false
    var body: some View {
        Button { show = true } label: {
            Image(systemName: "info.circle.fill").font(.system(size: 14)).foregroundStyle(Theme.ink3)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $show) {
            VStack(alignment: .leading, spacing: 8) {
                Text(item.title.s).font(.h3).foregroundStyle(Theme.ink)
                Text(item.body.s).font(.body2).foregroundStyle(Theme.ink2).fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
            .frame(width: 290)
            .presentationCompactAdaptation(.popover)
        }
    }
}

struct EmptyCard: View {
    let symbol: String
    let title: String
    let text: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 34, weight: .bold)).foregroundStyle(Theme.violet.opacity(0.7))
            Text(title).font(.h3).foregroundStyle(Theme.ink)
            Text(text).font(.body2).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 22)
    }
}
