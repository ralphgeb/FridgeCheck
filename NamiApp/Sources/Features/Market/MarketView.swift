import SwiftUI

struct MarketView: View {
    @EnvironmentObject var model: AppModel
    @State private var search = ""
    @State private var sector: Sector?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    MarketPulse()
                    movers
                    if !watch.isEmpty {
                        SectionTitle(text: tr("Watchlist", "قائمة المتابعة"))
                        list(watch)
                    }
                    SectionTitle(text: tr("Companies", "الشركات"))
                    sectorChips
                    list(filtered(Market.stocks))
                    SectionTitle(text: tr("Funds and savings", "الصناديق والادخار"))
                    list([Market.index, Market.saver])
                    Text(tr("All companies are made up for learning. Prices move every morning at 6:00 and are the same for everyone, so your class sees the same market.",
                            "كل الشركات خيالية للتعلّم. تتحرك الأسعار كل صباح في السادسة وهي نفسها للجميع، فيرى صفك السوق نفسه."))
                        .font(.small).foregroundStyle(Theme.ink3).padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
                .readable()
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(tr("Market", "السوق"))
            .searchable(text: $search, prompt: tr("Search companies", "ابحث عن شركة"))
            .navigationDestination(for: String.self) { t in
                if let c = Market.company(t) { CompanyView(company: c) }
            }
        }
    }

    private var watch: [Company] {
        search.isEmpty ? model.state.watchlist.compactMap { Market.company($0) } : []
    }

    private func filtered(_ cs: [Company]) -> [Company] {
        cs.filter { c in
            (sector == nil || c.sector == sector) &&
            (search.isEmpty || c.name.en.localizedCaseInsensitiveContains(search) || c.name.ar.contains(search) || c.ticker.localizedCaseInsensitiveContains(search))
        }
    }

    private func list(_ cs: [Company]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(cs.enumerated()), id: \.element.id) { i, c in
                NavigationLink(value: c.ticker) { CompanyRow(company: c) }
                    .buttonStyle(.plain)
                if i < cs.count - 1 { Divider().overlay(Theme.line).padding(.leading, 58) }
            }
        }
        .card(padding: 12)
    }

    private var sectorChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(nil, tr("All", "الكل"), "circle.grid.2x2.fill", Theme.violet)
                ForEach(Sector.allCases.filter { $0 != .fund && $0 != .savings }) { s in
                    chip(s, s.name.s, s.symbol, s.color)
                }
            }
        }
    }

    private func chip(_ s: Sector?, _ title: String, _ symbol: String, _ color: Color) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.snappy) { sector = s }
        } label: {
            Label(title, systemImage: symbol)
                .font(.rounded(13, .bold))
                .foregroundStyle(sector == s ? .white : Theme.ink)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(sector == s ? color : Theme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.line, lineWidth: sector == s ? 0 : 1))
        }
        .buttonStyle(.plain)
    }

    private var movers: some View {
        let sorted = Market.stocks.sorted { abs(model.change($0.ticker)) > abs(model.change($1.ticker)) }.prefix(5)
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: tr("Today's big movers", "أكبر المتحركين اليوم"))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(sorted)) { c in
                        NavigationLink(value: c.ticker) { MoverCard(company: c) }.buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 6)
            }
        }
    }
}

struct MoverCard: View {
    @EnvironmentObject var model: AppModel
    let company: Company
    var body: some View {
        let reason = MarketEngine.shared.reason(company.ticker, model.today)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                IconTile(symbol: company.symbol, color: company.color, size: 34)
                Spacer()
                ChangePill(change: model.change(company.ticker))
            }
            Text(company.name.s).font(.h3).foregroundStyle(Theme.ink).lineLimit(1)
            Text(reason.title.s).font(.rounded(12)).foregroundStyle(Theme.ink2).lineLimit(3)
                .frame(height: 48, alignment: .top)
        }
        .padding(14)
        .frame(width: 190)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line.opacity(0.6), lineWidth: 0.5))
    }
}

/// How the whole market did this morning.
struct MarketPulse: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let m = MarketEngine.shared
        let up = Market.stocks.filter { model.change($0.ticker) > 0 }.count
        let idx = m.series("N10", from: model.today - 60, to: model.today).map(\.price)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr("Numuu 10 Index", "مؤشر نُمُوّ ١٠")).font(.small).foregroundStyle(Theme.ink2)
                    Text(Fmt.num(model.price("N10"), decimals: 2)).font(.big).foregroundStyle(Theme.ink)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    ChangePill(change: model.change("N10"), big: true)
                    Text(tr("\(up) up · \(10 - up) down", "\(up) صاعدة · \(10 - up) هابطة")).font(.tiny).foregroundStyle(Theme.ink2)
                }
            }
            Sparkline(values: idx).frame(height: 54)
            HStack(spacing: 3) {
                ForEach(Market.stocks) { c in
                    RoundedRectangle(cornerRadius: 3).fill(Theme.change(model.change(c.ticker)))
                        .frame(height: 6)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .card()
    }
}
