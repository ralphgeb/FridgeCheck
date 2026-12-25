import SwiftUI
import Charts

enum ChartRange: String, CaseIterable, Identifiable {
    case w1, m1, m3, y1, all
    var id: String { rawValue }
    var days: Int {
        switch self {
        case .w1: 7
        case .m1: 30
        case .m3: 90
        case .y1: 365
        case .all: 3000
        }
    }
    var label: String {
        switch self {
        case .w1: tr("1W", "أسبوع")
        case .m1: tr("1M", "شهر")
        case .m3: tr("3M", "٣ أشهر")
        case .y1: tr("1Y", "سنة")
        case .all: tr("All", "الكل")
        }
    }
}

struct ChartPoint: Identifiable {
    let day: Int
    let value: Double
    var id: Int { day }
    var date: Date { MarketEngine.shared.date(of: day) }
}

/// A big touchable price chart: drag along it to read any day. Time always runs left to right,
/// in Arabic too, as finance charts do.
struct PriceChart: View {
    let points: [ChartPoint]
    var benchmark: [ChartPoint]? = nil
    var height: CGFloat = 220
    var baseline: Double? = nil
    var onScrub: (ChartPoint?) -> Void = { _ in }

    @State private var picked: ChartPoint?

    private var color: Color {
        guard let a = points.first?.value, let b = points.last?.value else { return Theme.violet }
        return b >= (baseline ?? a) ? Theme.up : Theme.down
    }

    private var yDomain: ClosedRange<Double> {
        let vals = points.map(\.value) + (benchmark?.map(\.value) ?? [])
        let lo = vals.min() ?? 0, hi = vals.max() ?? 1
        let pad = max((hi - lo) * 0.12, hi * 0.002)
        return (lo - pad)...(hi + pad)
    }

    var body: some View {
        Chart {
            ForEach(points) { p in
                AreaMark(x: .value("Day", p.date), yStart: .value("Low", yDomain.lowerBound), yEnd: .value("Price", p.value))
                    .foregroundStyle(LinearGradient(colors: [color.opacity(0.28), color.opacity(0.0)], startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.monotone)
                LineMark(x: .value("Day", p.date), y: .value("Price", p.value), series: .value("S", "mine"))
                    .foregroundStyle(color)
                    .lineStyle(StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.monotone)
            }
            if let benchmark {
                ForEach(benchmark) { p in
                    LineMark(x: .value("Day", p.date), y: .value("Price", p.value), series: .value("S", "index"))
                        .foregroundStyle(Theme.ink3)
                        .lineStyle(StrokeStyle(lineWidth: 1.6, dash: [4, 4]))
                        .interpolationMethod(.monotone)
                }
            }
            if let baseline {
                RuleMark(y: .value("Start", baseline))
                    .foregroundStyle(Theme.ink3.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 4]))
            }
            if let picked {
                RuleMark(x: .value("Day", picked.date)).foregroundStyle(Theme.ink3)
                PointMark(x: .value("Day", picked.date), y: .value("Price", picked.value))
                    .foregroundStyle(color).symbolSize(120)
            }
        }
        .chartYScale(domain: yDomain)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartOverlay { proxy in
            GeometryReader { g in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            guard let frame = proxy.plotFrame else { return }
                            let x = v.location.x - g[frame].origin.x
                            if let d: Date = proxy.value(atX: x) {
                                let near = points.min { abs($0.date.timeIntervalSince(d)) < abs($1.date.timeIntervalSince(d)) }
                                if near?.day != picked?.day { Haptics.tap() }
                                picked = near
                                onScrub(near)
                            }
                        }
                        .onEnded { _ in picked = nil; onScrub(nil) })
            }
        }
        .frame(height: height)
        .environment(\.layoutDirection, .leftToRight)
    }
}

struct Sparkline: View {
    let values: [Double]
    var color: Color? = nil
    /// A soft wash under the line.
    var fill = false
    var body: some View {
        let c = color ?? ((values.last ?? 0) >= (values.first ?? 0) ? Theme.up : Theme.down)
        let lo = values.min() ?? 0, hi = values.max() ?? 1
        let base = lo - (hi - lo) * 0.1 - 0.0001
        Chart {
            ForEach(Array(values.enumerated()), id: \.offset) { i, v in
                if fill {
                    AreaMark(x: .value("i", i), yStart: .value("lo", base), yEnd: .value("v", v))
                        .foregroundStyle(LinearGradient(colors: [c.opacity(0.22), c.opacity(0.0)], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.monotone)
                }
                LineMark(x: .value("i", i), y: .value("v", v))
                    .foregroundStyle(c)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                    .interpolationMethod(.monotone)
            }
        }
        .chartYScale(domain: base...(hi + (hi - lo) * 0.1 + 0.0001))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .environment(\.layoutDirection, .leftToRight)
    }
}

struct RangePicker: View {
    @Binding var range: ChartRange
    var body: some View {
        HStack(spacing: 6) {
            ForEach(ChartRange.allCases) { r in
                Button {
                    Haptics.tap()
                    withAnimation(.snappy) { range = r }
                } label: {
                    Text(r.label)
                        .font(.rounded(13, .bold))
                        .foregroundStyle(range == r ? .white : Theme.ink2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(range == r ? Theme.violet : Theme.card2, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// A donut of how the money is split.
struct Donut: View {
    let slices: [(label: String, value: Double, color: Color)]
    var thickness: CGFloat = 22
    var body: some View {
        Chart {
            ForEach(Array(slices.enumerated()), id: \.offset) { _, s in
                SectorMark(angle: .value("v", s.value), innerRadius: .ratio(0.64), angularInset: 1.6)
                    .foregroundStyle(s.color)
                    .cornerRadius(4)
            }
        }
        .chartLegend(.hidden)
    }
}
