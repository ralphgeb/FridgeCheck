import SwiftUI
import UIKit

// Nami's look: deep, glossy backgrounds and electric colours, like a teen banking app, with big
// rounded numbers. Every colour has a light and a dark value.

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }

    /// Blends towards another colour (iOS 17 has no Color.mix).
    func mix(_ other: Color, _ amount: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(amount)
        return Color(.sRGB, red: Double(r1 + (r2 - r1) * t), green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t), opacity: Double(a1 + (a2 - a1) * t))
    }

    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { trait in
            let h = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((h >> 16) & 0xFF) / 255,
                           green: CGFloat((h >> 8) & 0xFF) / 255,
                           blue: CGFloat(h & 0xFF) / 255, alpha: 1)
        })
    }
}

enum Theme {
    // brand
    static let violet = Color(hex: 0x7C5CFF)
    static let grape = Color(hex: 0xB24CFF)
    static let coral = Color(hex: 0xFF5C7A)
    static let mint = Color(hex: 0x2EE6A6)
    static let sky = Color(hex: 0x4CC9FF)
    static let sun = Color(hex: 0xFFC83D)
    static let tangerine = Color(hex: 0xFF8A3D)
    static let teal = Color(hex: 0x1FC7C0)
    static let pink = Color(hex: 0xFF5FC8)
    static let indigo = Color(hex: 0x5468FF)
    static let lime = Color(hex: 0x9BE15D)

    // surfaces
    static let bg = Color.dynamic(light: 0xF4F3FC, dark: 0x0A0A17)
    static let card = Color.dynamic(light: 0xFFFFFF, dark: 0x16162A)
    static let card2 = Color.dynamic(light: 0xEFEDFB, dark: 0x1F1F38)
    static let line = Color.dynamic(light: 0xE4E1F5, dark: 0x2A2A47)
    static let ink = Color.dynamic(light: 0x14132B, dark: 0xF3F2FF)
    static let ink2 = Color.dynamic(light: 0x5E5B7E, dark: 0xA3A1C7)
    static let ink3 = Color.dynamic(light: 0x9A97B8, dark: 0x6C6A91)

    // meaning
    static let up = Color.dynamic(light: 0x10B981, dark: 0x2EE6A6)
    static let down = Color.dynamic(light: 0xF0365A, dark: 0xFF5C7A)

    static let brandGradient = LinearGradient(colors: [violet, grape, coral],
                                              startPoint: .topLeading, endPoint: .bottomTrailing)
    static let mintGradient = LinearGradient(colors: [Color(hex: 0x12C98E), mint],
                                             startPoint: .topLeading, endPoint: .bottomTrailing)
    static func gradient(_ c: Color) -> LinearGradient {
        LinearGradient(colors: [c, c.opacity(0.72)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func change(_ v: Double) -> Color { v > 0.00005 ? up : (v < -0.00005 ? down : ink2) }
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
    static let hero = Font.system(size: 44, weight: .bold, design: .rounded)
    static let big = Font.system(size: 30, weight: .bold, design: .rounded)
    static let h2 = Font.system(size: 22, weight: .bold, design: .rounded)
    static let h3 = Font.system(size: 17, weight: .semibold, design: .rounded)
    static let body2 = Font.system(size: 15, weight: .regular, design: .rounded)
    static let small = Font.system(size: 13, weight: .medium, design: .rounded)
    static let tiny = Font.system(size: 11, weight: .semibold, design: .rounded)
}

// MARK: - Building blocks

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    var color: Color = Theme.card
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.line.opacity(0.6), lineWidth: 0.5))
    }
}

extension View {
    func card(padding: CGFloat = 16, color: Color = Theme.card) -> some View {
        modifier(CardStyle(padding: padding, color: color))
    }

    /// Reads wide on an iPad without stretching lines across the whole screen.
    func readable(_ width: CGFloat = 720) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }
}

struct BigButton: ButtonStyle {
    var color: Color = Theme.violet
    var filled = true
    var disabled = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rounded(17, .bold))
            .foregroundStyle(filled ? .white : color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background {
                // a chunky, game-like bottom edge that presses down
                ZStack {
                    if filled && !disabled {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(color.mix(.black, 0.25))
                            .offset(y: configuration.isPressed ? 1 : 4)
                    }
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(filled ? (disabled ? Theme.ink3 : color) : color.opacity(0.12))
                }
            }
            .offset(y: configuration.isPressed ? 3 : 0)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct Chip: View {
    let text: String
    var symbol: String? = nil
    var color: Color = Theme.violet
    var filled = false
    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).font(.system(size: 11, weight: .bold)) }
            Text(text).font(.tiny)
        }
        .foregroundStyle(filled ? .white : color)
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(filled ? color : color.opacity(0.14), in: Capsule())
    }
}

struct ChangePill: View {
    let change: Double
    var big = false
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: change >= 0 ? "arrow.up.right" : "arrow.down.right")
                .font(.system(size: big ? 13 : 10, weight: .heavy))
            Text(Fmt.pct(change)).font(big ? .rounded(15, .bold) : .rounded(12, .bold))
        }
        .foregroundStyle(Theme.change(change))
        .padding(.horizontal, big ? 10 : 7).padding(.vertical, big ? 6 : 4)
        .background(Theme.change(change).opacity(0.13), in: Capsule())
        .environment(\.layoutDirection, .leftToRight)
    }
}

struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 44
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(Theme.gradient(color))
            .frame(width: size, height: size)
            .overlay(Image(systemName: symbol).font(.system(size: size * 0.45, weight: .bold)).foregroundStyle(.white))
            .shadow(color: color.opacity(0.35), radius: 6, y: 3)
    }
}

struct SectionTitle: View {
    let text: String
    var action: (title: String, run: () -> Void)? = nil
    var body: some View {
        HStack {
            Text(text).font(.h2).foregroundStyle(Theme.ink)
            Spacer()
            if let action {
                Button(action.title, action: action.run).font(.rounded(14, .semibold)).foregroundStyle(Theme.violet)
            }
        }
        .padding(.top, 8)
    }
}

struct ProgressRing: View {
    let progress: Double
    var color: Color = Theme.violet
    var width: CGFloat = 8
    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.16), lineWidth: width)
            Circle().trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

struct ProgressBar: View {
    let progress: Double
    var color: Color = Theme.mint
    var height: CGFloat = 12
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.card2)
                Capsule().fill(color)
                    .frame(width: max(height, g.size.width * min(1, max(0, progress))))
                    .overlay(alignment: .top) {
                        Capsule().fill(.white.opacity(0.35)).frame(height: height * 0.28).padding(.horizontal, 6).padding(.top, 3)
                    }
                    .opacity(progress <= 0 ? 0 : 1)
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: progress)
    }
}

struct Avatar: View {
    let emoji: String
    let color: Color
    var size: CGFloat = 44
    var body: some View {
        Circle().fill(Theme.gradient(color))
            .frame(width: size, height: size)
            .overlay(Text(emoji).font(.system(size: size * 0.55)))
            .overlay(Circle().strokeBorder(.white.opacity(0.6), lineWidth: size > 60 ? 3 : 1.5))
    }
}

/// Little bursts of colour when something good happens.
struct Confetti: View {
    @State private var go = false
    let colors: [Color] = [Theme.violet, Theme.mint, Theme.coral, Theme.sun, Theme.sky, Theme.pink]
    var body: some View {
        GeometryReader { g in
            ZStack {
                ForEach(0..<60, id: \.self) { i in
                    let x = CGFloat((i * 37) % 100) / 100 * g.size.width
                    let delay = Double((i * 13) % 10) / 20
                    RoundedRectangle(cornerRadius: 2)
                        .fill(colors[i % colors.count])
                        .frame(width: 8, height: i % 3 == 0 ? 14 : 8)
                        .rotationEffect(.degrees(go ? Double(i * 47) : 0))
                        .position(x: x + (go ? CGFloat((i % 7) - 3) * 18 : 0), y: go ? g.size.height + 40 : -30)
                        .animation(.easeIn(duration: 1.8 + Double(i % 5) * 0.25).delay(delay), value: go)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { go = true }
    }
}

enum Haptics {
    static var enabled = true
    static func tap() { if enabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    static func success() { if enabled { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
    static func error() { if enabled { UINotificationFeedbackGenerator().notificationOccurred(.error) } }
}
