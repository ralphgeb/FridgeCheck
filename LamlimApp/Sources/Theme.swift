import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: alpha)
    }
}

/// Lamlim's palette: turquoise tiles, saffron gold, pomegranate red, warm sand, a deep night blue for outlines.
enum Theme {
    static let teal = Color(hex: 0x16A6A0)
    static let tealDeep = Color(hex: 0x0B7A7A)
    static let tealDark = Color(hex: 0x085A5E)
    static let sky = Color(hex: 0x7FD8E0)
    static let gold = Color(hex: 0xFFC233)
    static let goldDeep = Color(hex: 0xE89A12)
    static let red = Color(hex: 0xF0504A)
    static let redDeep = Color(hex: 0xB8322F)
    static let green = Color(hex: 0x6BCB3C)
    static let greenDeep = Color(hex: 0x3F9A21)
    static let sand = Color(hex: 0xFCEBD0)
    static let sandDeep = Color(hex: 0xE8C99A)
    static let plum = Color(hex: 0x6C3FC6)
    static let night = Color(hex: 0x1D2B5C)       // outline colour for titles and trays
    static let ink = Color(hex: 0x3A2A22)

    /// Big playful headline font (Lalezar). Arabic and Latin.
    static func display(_ size: CGFloat) -> Font { .custom("Lalezar", size: size) }
    /// Rounded body font (Baloo Bhaijaan 2), heavy weights for game labels.
    static func body(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .custom("Baloo Bhaijaan 2", size: size).weight(weight)
    }
}

/// Eastern Arabic digits: ١٢٣.
/// Numbers in Arabic-Indic digits (١٢٣), as most Gulf games show them. The "ar" locale now gives Latin digits, so map them by hand.
func ar(_ n: Int) -> String {
    let digits = Array("٠١٢٣٤٥٦٧٨٩")
    return String(String(n).map { c in c.wholeNumberValue.map { digits[$0] } ?? c })
}

/// Game-style text: a thick coloured outline and a drop edge underneath, like the titles in big puzzle games.
struct StrokeText: View {
    let text: String
    var size: CGFloat = 40
    var fill: Color = .white
    var stroke: Color = Theme.night
    var width: CGFloat = 3
    var font: Font? = nil

    var body: some View {
        let f = font ?? Theme.display(size)
        let base = Text(text).font(f)
        ZStack {
            // drop edge
            ForEach(0..<12, id: \.self) { i in
                let a = Double(i) / 12 * 2 * .pi
                base.foregroundStyle(stroke).offset(x: cos(a) * width, y: sin(a) * width + width * 1.3)
            }
            // outline
            ForEach(0..<16, id: \.self) { i in
                let a = Double(i) / 16 * 2 * .pi
                base.foregroundStyle(stroke).offset(x: cos(a) * width, y: sin(a) * width)
            }
            base.foregroundStyle(fill)
        }
        .fixedSize()
        .accessibilityElement().accessibilityLabel(text)
    }
}

/// A big squishy button: flat colour, darker edge below, white outlined label. Pops and clicks when pressed.
struct GameButtonStyle: ButtonStyle {
    var fill: Color = Theme.green
    var edge: Color = Theme.greenDeep
    var height: CGFloat = 64
    var radius: CGFloat = 22
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .frame(maxWidth: .infinity).frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill)
                    .overlay(alignment: .top) {
                        RoundedRectangle(cornerRadius: radius - 6, style: .continuous).fill(.white.opacity(0.25))
                            .frame(height: height * 0.32).padding(.horizontal, 10).padding(.top, 5)
                    }
            )
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Theme.night.opacity(0.85), lineWidth: 3))
            .offset(y: down ? 5 : 0)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous).fill(edge)
                    .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Theme.night.opacity(0.85), lineWidth: 3))
                    .offset(y: 6)
            )
            .padding(.bottom, 6)
            .scaleEffect(down ? 0.97 : 1)
            .animation(.spring(response: 0.18, dampingFraction: 0.6), value: down)
            .onChange(of: down) { _, d in if d { Sound.shared.play(.click) ; Haptics.tap() } }
    }
}

/// An eight-pointed star tile pattern, drawn faintly over backgrounds.
struct StarPattern: View {
    var color: Color = .white.opacity(0.08)
    var spacing: CGFloat = 56
    var body: some View {
        Canvas { ctx, size in
            let s = spacing
            var y: CGFloat = 0, row = 0
            while y < size.height + s {
                var x: CGFloat = row % 2 == 0 ? 0 : s / 2
                while x < size.width + s {
                    ctx.fill(Self.star(center: CGPoint(x: x, y: y), r: s * 0.32), with: .color(color))
                    x += s
                }
                y += s * 0.5; row += 1
            }
        }
        .allowsHitTesting(false)
    }

    /// Two overlapping squares, the classic khatam.
    static func star(center c: CGPoint, r: CGFloat) -> Path {
        var p = Path()
        for k in 0..<2 {
            let rot = Double(k) * .pi / 4
            var sq = Path()
            for i in 0..<4 {
                let a = rot + Double(i) * .pi / 2 + .pi / 4
                let pt = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
                if i == 0 { sq.move(to: pt) } else { sq.addLine(to: pt) }
            }
            sq.closeSubpath()
            p.addPath(sq)
        }
        return p
    }
}

/// A rounded panel with the outlined game look.
struct Panel<Content: View>: View {
    var fill: Color = Theme.sand
    var edge: Color = Theme.sandDeep
    var radius: CGFloat = 26
    @ViewBuilder var content: Content
    var body: some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Theme.night, lineWidth: 3))
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(edge)
                .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Theme.night, lineWidth: 3))
                .offset(y: 6))
            .padding(.bottom, 6)
    }
}

/// The coin counter pill used on every screen.
struct CoinPill: View {
    let coins: Int
    var plus = false            // shows a green + (it opens the store)
    var body: some View {
        HStack(spacing: 6) {
            if plus {
                Image(systemName: "plus").font(.system(size: 13, weight: .black)).foregroundStyle(.white)
                    .frame(width: 22, height: 22).background(Circle().fill(Theme.green)).overlay(Circle().strokeBorder(Theme.night, lineWidth: 1.5))
                    .padding(.leading, -8)
            }
            Text(ar(coins)).font(Theme.body(20, .heavy)).foregroundStyle(.white).monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1).fixedSize()
            CoinIcon().frame(width: 30, height: 30)
        }
        .padding(.leading, 14).padding(.trailing, 6).frame(height: 40)
        .background(Capsule().fill(Theme.night.opacity(0.55)))
        .overlay(Capsule().strokeBorder(Theme.night, lineWidth: 2.5))
    }
}

struct CoinIcon: View {
    var body: some View {
        ZStack {
            Circle().fill(Theme.goldDeep)
            Circle().fill(Theme.gold).padding(3)
            GeometryReader { g in
                StarPattern.star(center: CGPoint(x: g.size.width / 2, y: g.size.height / 2), r: g.size.width * 0.24)
                    .fill(Color(hex: 0xFFE7A0))
            }
            Circle().strokeBorder(Theme.night, lineWidth: 2)
        }
    }
}
