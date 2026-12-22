import SwiftUI

/// The drawings on lesson cards. Each one animates in, so lessons feel alive.
struct LessonVisual: View {
    let visual: Visual
    @State private var shown = false

    var body: some View {
        content
            .frame(maxWidth: .infinity)
            .frame(height: 170)
            .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.75).delay(0.1)) { shown = true } }
    }

    @ViewBuilder private var content: some View {
        switch visual {
        case .icon(let s, let c):
            ZStack {
                Circle().fill(c.opacity(0.14)).frame(width: 150, height: 150).scaleEffect(shown ? 1 : 0.6)
                Circle().fill(c.opacity(0.18)).frame(width: 110, height: 110)
                Image(systemName: s).font(.system(size: 54, weight: .bold)).foregroundStyle(Theme.gradient(c))
                    .scaleEffect(shown ? 1 : 0.3).rotationEffect(.degrees(shown ? 0 : -25))
            }
        case .pizza(let n, let owned):
            PizzaView(slices: n, owned: owned, shown: shown)
        case .line(let t):
            TrendLine(trend: t, progress: shown ? 1 : 0).padding(.horizontal, 24)
        case .compare:
            CompareLines(progress: shown ? 1 : 0)
        case .percent(let a, let b):
            PercentBars(from: a, to: b, shown: shown)
        case .seesaw(let buyers, let sellers):
            Seesaw(buyers: buyers, sellers: sellers, shown: shown)
        case .coins:
            CoinStack(shown: shown)
        case .news(let t):
            NewsPaper(headline: t.s, shown: shown)
        case .candle(let up):
            CandleDiagram(up: up, shown: shown)
        case .baskets(let one):
            Baskets(one: one, shown: shown)
        case .growth(let r, let y):
            GrowthBars(rate: r, years: y, shown: shown)
        case .axes:
            AxesDiagram(progress: shown ? 1 : 0)
        case .donut(let v):
            Donut(slices: v.enumerated().map { (label: "", value: $0.element, color: [Theme.violet, Theme.mint, Theme.coral, Theme.sky, Theme.sun][$0.offset % 5]) })
                .frame(width: 150, height: 150)
                .rotationEffect(.degrees(shown ? 0 : -90))
                .scaleEffect(shown ? 1 : 0.5)
        case .morning:
            MorningLoop(shown: shown)
        case .twoSavers:
            TwoSavers(shown: shown)
        }
    }
}

// MARK: - Pieces

private struct PizzaView: View {
    let slices: Int
    let owned: Int
    let shown: Bool
    var body: some View {
        ZStack {
            ForEach(0..<slices, id: \.self) { i in
                let a = Double(i) / Double(slices) * 360
                let b = Double(i + 1) / Double(slices) * 360
                Slice(start: .degrees(a - 90), end: .degrees(b - 90))
                    .fill(i < owned ? AnyShapeStyle(Theme.mintGradient) : AnyShapeStyle(Theme.violet.opacity(0.22 + 0.06 * Double(i % 2))))
                    .overlay(Slice(start: .degrees(a - 90), end: .degrees(b - 90)).stroke(Theme.card, lineWidth: 3))
                    .offset(i < owned ? CGSize(width: shown ? 14 : 0, height: shown ? -14 : 0) : .zero)
            }
            Image(systemName: "building.2.fill").font(.system(size: 26, weight: .bold)).foregroundStyle(Theme.violet)
                .padding(10).background(Theme.card, in: Circle())
        }
        .frame(width: 150, height: 150)
        .overlay(alignment: .topTrailing) {
            Chip(text: tr("Your share", "سهمك"), symbol: "hand.point.up.left.fill", color: Theme.up, filled: true)
                .offset(x: 50, y: -8).opacity(shown ? 1 : 0)
        }
    }
}

private struct Slice: Shape {
    let start: Angle
    let end: Angle
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        p.move(to: c)
        p.addArc(center: c, radius: min(r.width, r.height) / 2, startAngle: start, endAngle: end, clockwise: false)
        p.closeSubpath()
        return p
    }
}

func trendValues(_ t: Trend) -> [Double] {
    switch t {
    case .up: [10, 12, 11, 14, 13, 16, 15, 18, 17, 21, 20, 24]
    case .down: [24, 22, 23, 20, 21, 18, 19, 16, 17, 14, 15, 12]
    case .flat: [16, 18, 15, 17, 16, 18, 15, 17, 16, 18, 15, 16.5]
    case .zigzag: [12, 15, 11, 16, 13, 18, 14, 17, 15, 20, 16, 19]
    case .wild: [14, 22, 9, 20, 6, 18, 25, 11, 21, 8, 24, 16]
    case .calm: [15, 15.4, 15.2, 15.7, 15.5, 16, 15.9, 16.3, 16.1, 16.6, 16.5, 17]
    case .dip: [10, 12, 14, 15, 17, 19, 21, 22, 24, 23, 21, 20.5]
    case .crash: [20, 21, 20, 19, 17, 14, 10, 8, 9, 11, 12, 13]
    }
}

struct LinePath: Shape {
    let values: [Double]
    var progress: Double
    var animatableData: Double { get { progress } set { progress = newValue } }
    func path(in r: CGRect) -> Path {
        var p = Path()
        let lo = values.min() ?? 0, hi = values.max() ?? 1
        let n = max(1, values.count - 1)
        func pt(_ i: Int) -> CGPoint {
            CGPoint(x: r.minX + r.width * CGFloat(i) / CGFloat(n),
                    y: r.maxY - r.height * CGFloat((values[i] - lo) / max(0.0001, hi - lo)))
        }
        guard !values.isEmpty else { return p }
        p.move(to: pt(0))
        for i in 1..<values.count { p.addLine(to: pt(i)) }
        return p.trimmedPath(from: 0, to: progress)
    }
}

private struct TrendLine: View {
    let trend: Trend
    let progress: Double
    var body: some View {
        let v = trendValues(trend)
        let up = (v.last ?? 0) >= (v.first ?? 0) && trend != .flat
        let c = trend == .flat ? Theme.sky : (up ? Theme.up : Theme.down)
        ZStack {
            GridBackdrop()
            LinePath(values: v, progress: progress)
                .stroke(c, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                .shadow(color: c.opacity(0.4), radius: 8, y: 4)
                .padding(18)
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

private struct GridBackdrop: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.card2)
            .overlay {
                VStack { ForEach(0..<4, id: \.self) { _ in Spacer(); Rectangle().fill(Theme.line).frame(height: 1) }; Spacer() }
                    .padding(.horizontal, 12)
            }
    }
}

private struct CompareLines: View {
    let progress: Double
    var body: some View {
        ZStack(alignment: .topLeading) {
            GridBackdrop()
            LinePath(values: trendValues(.calm).map { $0 * 1.0 + 4 }, progress: progress)
                .stroke(Theme.sky, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)).padding(22)
            LinePath(values: trendValues(.wild), progress: progress)
                .stroke(Theme.coral, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)).padding(22)
            HStack {
                Chip(text: tr("Calm", "هادئ"), symbol: "tortoise.fill", color: Theme.sky, filled: true)
                Chip(text: tr("Wild", "جامح"), symbol: "hare.fill", color: Theme.coral, filled: true)
            }.padding(10)
        }
        .padding(.horizontal, 24)
        .environment(\.layoutDirection, .leftToRight)
    }
}

private struct PercentBars: View {
    let from: Double
    let to: Double
    let shown: Bool
    var body: some View {
        let hi = max(from, to)
        let change = to / from - 1
        HStack(alignment: .bottom, spacing: 28) {
            bar(from, hi, Theme.ink3, Fmt.money(from, decimals: 0))
            Image(systemName: "arrow.right").font(.title2.bold()).foregroundStyle(Theme.ink3).padding(.bottom, 40)
            bar(to, hi, Theme.change(change), Fmt.money(to, decimals: 0))
        }
        .overlay(alignment: .top) { ChangePill(change: change, big: true).opacity(shown ? 1 : 0).offset(y: -4) }
        .environment(\.layoutDirection, .leftToRight)
    }
    func bar(_ v: Double, _ hi: Double, _ c: Color, _ label: String) -> some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.gradient(c))
                .frame(width: 64, height: shown ? 110 * v / hi : 6)
            Text(label).font(.rounded(15, .bold)).foregroundStyle(Theme.ink)
        }
    }
}

private struct Seesaw: View {
    let buyers: Int
    let sellers: Int
    let shown: Bool
    var body: some View {
        let tilt = Double(sellers - buyers) * 4
        VStack(spacing: 6) {
            HStack(alignment: .bottom) {
                people(buyers, Theme.up, tr("Buyers", "مشترون"))
                Spacer()
                people(sellers, Theme.down, tr("Sellers", "بائعون"))
            }
            .padding(.horizontal, 30)
            ZStack {
                Capsule().fill(Theme.ink2).frame(height: 8).padding(.horizontal, 20)
                    .rotationEffect(.degrees(shown ? tilt : 0))
                Triangle().fill(Theme.ink3).frame(width: 30, height: 24).offset(y: 16)
            }
            HStack(spacing: 6) {
                Image(systemName: buyers > sellers ? "arrow.up" : (buyers < sellers ? "arrow.down" : "equal"))
                Text(buyers > sellers ? tr("Price goes up", "السعر يرتفع") : buyers < sellers ? tr("Price goes down", "السعر ينخفض") : tr("Price holds", "السعر ثابت"))
            }
            .font(.rounded(15, .bold))
            .foregroundStyle(buyers > sellers ? Theme.up : (buyers < sellers ? Theme.down : Theme.ink2))
            .padding(.top, 14)
        }
        .environment(\.layoutDirection, .leftToRight)
    }
    func people(_ n: Int, _ c: Color, _ label: String) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: -6) {
                ForEach(0..<n, id: \.self) { _ in
                    Image(systemName: "person.fill").font(.system(size: 22)).foregroundStyle(c)
                        .padding(4).background(Theme.card, in: Circle())
                }
            }
            Text(label).font(.tiny).foregroundStyle(Theme.ink2)
        }
    }
}

private struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath() }
    }
}

private struct CoinStack: View {
    let shown: Bool
    var body: some View {
        ZStack {
            ForEach(0..<6, id: \.self) { i in
                Ellipse().fill(LinearGradient(colors: [Theme.sun, Theme.tangerine], startPoint: .top, endPoint: .bottom))
                    .frame(width: 110, height: 34)
                    .overlay(Ellipse().stroke(.white.opacity(0.5), lineWidth: 2))
                    .offset(y: shown ? CGFloat(40 - i * 14) : 60)
                    .animation(.spring(response: 0.5, dampingFraction: 0.6).delay(Double(i) * 0.06), value: shown)
            }
            Text("N$").font(.rounded(22, .heavy)).foregroundStyle(.white).offset(y: shown ? -32 : 60)
            Text("10,000").font(.rounded(28, .heavy)).foregroundStyle(Theme.ink).offset(y: shown ? -78 : 0).opacity(shown ? 1 : 0)
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

private struct NewsPaper: View {
    let headline: String
    let shown: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "newspaper.fill").foregroundStyle(Theme.pink)
                Text(tr("NUMUU MORNING NEWS", "أخبار نُمُوّ الصباحية")).font(.tiny).foregroundStyle(Theme.ink2)
                Spacer()
                ChangePill(change: 0.064)
            }
            Text(headline).font(.rounded(19, .bold)).foregroundStyle(Theme.ink)
            RoundedRectangle(cornerRadius: 3).fill(Theme.line).frame(height: 6)
            RoundedRectangle(cornerRadius: 3).fill(Theme.line).frame(width: 160, height: 6)
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
        .rotationEffect(.degrees(shown ? -2 : -12))
        .scaleEffect(shown ? 1 : 0.7)
        .padding(.horizontal, 30)
    }
}

private struct CandleDiagram: View {
    let up: Bool
    let shown: Bool
    var body: some View {
        let c = up ? Theme.up : Theme.down
        HStack(spacing: 18) {
            ZStack {
                Capsule().fill(c).frame(width: 4, height: shown ? 150 : 20)
                RoundedRectangle(cornerRadius: 6).fill(c).frame(width: 44, height: shown ? 80 : 10)
            }
            VStack(alignment: .leading, spacing: 14) {
                label(tr("High", "الأعلى"), "arrow.up.to.line")
                label(up ? tr("Close", "الإغلاق") : tr("Open", "الافتتاح"), "minus")
                label(up ? tr("Open", "الافتتاح") : tr("Close", "الإغلاق"), "minus")
                label(tr("Low", "الأدنى"), "arrow.down.to.line")
            }
            .opacity(shown ? 1 : 0)
        }
    }
    func label(_ t: String, _ s: String) -> some View {
        HStack(spacing: 6) { Image(systemName: s).font(.caption.bold()); Text(t).font(.rounded(14, .semibold)) }
            .foregroundStyle(Theme.ink2)
    }
}

private struct Baskets: View {
    let one: Bool
    let shown: Bool
    var body: some View {
        HStack(spacing: one ? 0 : 18) {
            ForEach(0..<(one ? 1 : 3), id: \.self) { b in
                VStack(spacing: -10) {
                    HStack(spacing: -4) {
                        ForEach(0..<(one ? 6 : 2), id: \.self) { i in
                            Ellipse().fill([Theme.sun, Theme.coral, Theme.sky, Theme.mint, Theme.violet, Theme.pink][(i + b * 2) % 6])
                                .frame(width: 22, height: 28)
                                .offset(y: shown ? 0 : -60)
                                .animation(.spring(response: 0.5, dampingFraction: 0.6).delay(Double(i + b) * 0.07), value: shown)
                        }
                    }
                    Image(systemName: "basket.fill").font(.system(size: 64)).foregroundStyle(Theme.tangerine)
                }
                .rotationEffect(.degrees(one && shown ? -8 : 0))
            }
        }
        .overlay(alignment: .bottom) {
            if one {
                Chip(text: tr("Risky!", "خطر!"), symbol: "exclamationmark.triangle.fill", color: Theme.down, filled: true).offset(y: 16)
            } else {
                Chip(text: tr("Spread out", "موزّع"), symbol: "checkmark", color: Theme.up, filled: true).offset(y: 16)
            }
        }
    }
}

private struct GrowthBars: View {
    let rate: Double
    let years: Int
    let shown: Bool
    var body: some View {
        let steps = min(years, 12)
        let every = max(1, years / steps)
        let vals = (0...steps).map { 100 * pow(1 + rate, Double($0 * every)) }
        let hi = vals.max() ?? 1
        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(Array(vals.enumerated()), id: \.offset) { i, v in
                    RoundedRectangle(cornerRadius: 5).fill(LinearGradient(colors: [Theme.sun, Theme.tangerine], startPoint: .top, endPoint: .bottom))
                        .frame(width: 16, height: shown ? max(6, 120 * v / hi) : 4)
                        .animation(.spring(response: 0.6).delay(Double(i) * 0.05), value: shown)
                }
            }
            HStack {
                Text(Fmt.money(100, decimals: 0)).font(.tiny)
                Spacer()
                Text("\(tr("Year", "سنة")) \(years): \(Fmt.money(vals.last ?? 0, decimals: 0))").font(.tiny)
            }
            .foregroundStyle(Theme.ink2)
            .frame(width: CGFloat(vals.count) * 21)
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

private struct AxesDiagram: View {
    let progress: Double
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinePath(values: trendValues(.zigzag), progress: progress)
                .stroke(Theme.violet, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .padding(.leading, 34).padding(.bottom, 30).padding(.trailing, 20).padding(.top, 10)
            Path { p in p.move(to: CGPoint(x: 28, y: 0)); p.addLine(to: CGPoint(x: 28, y: 146)); p.addLine(to: CGPoint(x: 300, y: 146)) }
                .stroke(Theme.ink2, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            Text(tr("time →", "الزمن ←").replacingOccurrences(of: "←", with: "→")).font(.tiny).foregroundStyle(Theme.ink2).offset(x: 230, y: 2)
            Text(tr("price", "السعر")).font(.tiny).foregroundStyle(Theme.ink2).rotationEffect(.degrees(-90)).offset(x: -8, y: -100)
        }
        .frame(width: 300, height: 150)
        .environment(\.layoutDirection, .leftToRight)
    }
}

private struct MorningLoop: View {
    let shown: Bool
    var body: some View {
        HStack(spacing: 8) {
            step("sunrise.fill", Theme.sun, tr("6:00 news", "أخبار ٦:٠٠"), 0)
            arrow
            step("brain.head.profile", Theme.violet, tr("You decide", "أنت تقرّر"), 1)
            arrow
            step("chart.line.uptrend.xyaxis", Theme.mint, tr("Next morning", "صباح الغد"), 2)
        }
    }
    var arrow: some View { Image(systemName: "chevron.forward").font(.headline.bold()).foregroundStyle(Theme.ink3) }
    func step(_ s: String, _ c: Color, _ t: String, _ i: Int) -> some View {
        VStack(spacing: 8) {
            IconTile(symbol: s, color: c, size: 58)
            Text(t).font(.rounded(12, .bold)).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
        }
        .frame(width: 88)
        .scaleEffect(shown ? 1 : 0.5).opacity(shown ? 1 : 0)
        .animation(.spring(response: 0.5, dampingFraction: 0.65).delay(Double(i) * 0.15), value: shown)
    }
}

private struct TwoSavers: View {
    let shown: Bool
    var body: some View {
        // invest 1,000 a year at 8%: Sara 15–25 then waits, Karim 25–65
        let ages = Array(stride(from: 15, through: 65, by: 5))
        func sara(_ age: Int) -> Double {
            var v = 0.0
            for a in 15...max(15, age) where a < age { v = v * 1.08 + (a < 25 ? 1000 : 0) }
            return v
        }
        func karim(_ age: Int) -> Double {
            var v = 0.0
            for a in 15...max(15, age) where a < age { v = v * 1.08 + (a >= 25 ? 1000 : 0) }
            return v
        }
        let hi = max(sara(65), karim(65))
        return VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(ages, id: \.self) { a in
                    HStack(alignment: .bottom, spacing: 2) {
                        RoundedRectangle(cornerRadius: 3).fill(Theme.pink).frame(width: 9, height: shown ? max(2, 120 * sara(a) / hi) : 2)
                        RoundedRectangle(cornerRadius: 3).fill(Theme.sky).frame(width: 9, height: shown ? max(2, 120 * karim(a) / hi) : 2)
                    }
                }
            }
            .animation(.spring(response: 0.9), value: shown)
            HStack(spacing: 14) {
                Chip(text: tr("Sara (starts at 15)", "سارة (تبدأ في ١٥)"), color: Theme.pink, filled: true)
                Chip(text: tr("Karim (starts at 25)", "كريم (يبدأ في ٢٥)"), color: Theme.sky, filled: true)
            }
            Text(tr("Age 15 → 65", "العمر ١٥ ← ٦٥").replacingOccurrences(of: "←", with: "→")).font(.tiny).foregroundStyle(Theme.ink2)
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}
