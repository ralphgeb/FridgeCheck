import SwiftUI

/// Home: the room you're tidying, clean and calm, with a big button to play.
struct HomeView: View {
    @ObservedObject var progress = Progress.shared
    var onPlay: (Int) -> Void
    @State private var gift: Int?
    @State private var settings = CommandLine.arguments.contains("-settings")
    @State private var bob = false

    var body: some View {
        let room = Rooms.room(forLevel: progress.level)
        ZStack {
            GeometryReader { g in
                let (img, info) = ArtStore.shared.room(room.art)
                let k = g.size.height / info.h
                // iPad (landscape): the whole room, over a soft blurred copy of it filling the sides
                if g.size.width > info.w * k {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).blur(radius: 30).clipped()
                }
                Image(uiImage: img).resizable()
                    .frame(width: info.w * k, height: info.h * k)
                    .position(x: g.size.width / 2, y: g.size.height / 2)
            }
            .ignoresSafeArea()
            LinearGradient(colors: [Color(hex: 0x0B3F4A).opacity(0.72), Color(hex: 0x0B3F4A).opacity(0.25), .clear, .black.opacity(0.4)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea().allowsHitTesting(false)

            VStack(spacing: 12) {
                HStack {
                    Button { withAnimation(.spring(response: 0.3)) { Shop.shared.open = true } } label: { CoinPill(coins: progress.coins, plus: true) }.buttonStyle(.plain)
                    Spacer()
                    Button {
                        if progress.giftReady {
                            let n = progress.claimGift()
                            Sound.shared.play(.unlock); Haptics.success()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { gift = n }
                        } else { Haptics.fail() }
                    } label: {
                        RoundGlossy(icon: "gift.fill", colors: [Color(hex: 0xFF8A5C), Color(hex: 0xE0442B)], size: 46)
                            .overlay(alignment: .topTrailing) {
                                if progress.giftReady {
                                    Circle().fill(Theme.green).frame(width: 16, height: 16)
                                        .overlay(Circle().strokeBorder(.white, lineWidth: 2)).offset(x: 3, y: -3)
                                }
                            }
                            .opacity(progress.giftReady ? 1 : 0.55)
                    }.buttonStyle(.plain)
                    Button { settings = true } label: {
                        Image(systemName: "gearshape.fill").font(.system(size: 22, weight: .black)).foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x3AA0FF), Color(hex: 0x1C63D6)], startPoint: .top, endPoint: .bottom)))
                            .overlay(Circle().strokeBorder(Color(hex: 0x0E3A8A), lineWidth: 2.5))
                    }.buttonStyle(.plain)
                }
                .padding(.horizontal, 18)

                // the rays and floating things are drawn behind and around the logo without taking up room
                GameLogo()
                    .scaleEffect(bob ? 1.02 : 0.98)
                    .frame(maxWidth: .infinity).frame(height: 300)
                    .background { SunRays().frame(width: 520, height: 520).opacity(0.45).allowsHitTesting(false) }

                Spacer()

                Button { onPlay(progress.level) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "play.fill").font(.system(size: 26, weight: .black)).foregroundStyle(.white)
                        StrokeText(text: t("المستوى \(ar(progress.level + 1))", "Level \(ar(progress.level + 1))"), size: 36, stroke: Color(hex: 0x1D6B1F), width: 2.5)
                    }
                    .environment(\.layoutDirection, Lang.direction)
                }
                .buttonStyle(GameButtonStyle(height: 80, radius: 26))
                .overlay(Shine().clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous)).padding(.bottom, 6).allowsHitTesting(false))
                .padding(.horizontal, 44)
                .scaleEffect(bob ? 1.03 : 1)

                Spacer().frame(height: 22)
            }
            .padding(.top, 8)
            .frame(maxWidth: 600)        // phone width on an iPad

            if let g = gift { GiftPopup(amount: g) { withAnimation { gift = nil } } }
        }
        .sheet(isPresented: $settings) { SettingsSheet().presentationDetents([.large]) }
        .onAppear { withAnimation(.easeInOut(duration: 1.6).repeatForever()) { bob = true } }
    }
}

/// The game's logo, in the chunky toy-box style of the genre but our own: لملم in glossy yellow bubble letters
/// sitting on a red majlis cushion with a Sadu band, and LAMLIM in white on the cushion.
struct GameLogo: View {
    var body: some View {
        ZStack(alignment: .top) {
            MajlisCushion()
                .frame(width: 316, height: 100)
                .overlay(alignment: .top) { BubbleText(text: "LAMLIM", font: .system(size: 50, weight: .black, design: .rounded),
                                      fill: [.white, Color(hex: 0xDCEBFF)], outline: 6).padding(.top, 12) }
                .padding(.top, 162)
            BubbleText(text: "لملم", font: Theme.display(134),
                       fill: [Color(hex: 0xFFF27A), Color(hex: 0xFFD21F), Color(hex: 0xFFA800)], outline: 7)
        }
        .frame(height: 274)
    }
}

/// Big toy-like letters: a colour gradient, a thick dark outline, a deeper edge underneath and a shine on top.
struct BubbleText: View {
    let text: String
    let font: Font
    let fill: [Color]
    var outline: CGFloat = 6
    var ink = Color(hex: 0x17306E)
    var body: some View {
        let base = Text(text).font(font)
        ZStack {
            // the 3D edge below
            ForEach(0..<16, id: \.self) { i in
                let a = Double(i) / 16 * 2 * .pi
                base.foregroundStyle(Color(hex: 0x0C1C47)).offset(x: cos(a) * outline, y: sin(a) * outline + outline * 0.9)
            }
            // the outline
            ForEach(0..<20, id: \.self) { i in
                let a = Double(i) / 20 * 2 * .pi
                base.foregroundStyle(ink).offset(x: cos(a) * outline, y: sin(a) * outline)
            }
            // a thin white ring just inside the dark outline, like a toy's painted edge
            ForEach(0..<16, id: \.self) { i in
                let a = Double(i) / 16 * 2 * .pi
                base.foregroundStyle(.white).offset(x: cos(a) * outline * 0.38, y: sin(a) * outline * 0.38)
            }
            base.foregroundStyle(LinearGradient(colors: fill, startPoint: .top, endPoint: .bottom))
            // shine on the top half of each letter
            base.foregroundStyle(.white.opacity(0.65))
                .mask(LinearGradient(colors: [.white, .white.opacity(0)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.42)))
        }
        .fixedSize()
        .shadow(color: .black.opacity(0.25), radius: 6, y: 5)
        .accessibilityElement().accessibilityLabel(text)
    }
}

/// A plump red floor cushion from a majlis: a darker side underneath, a Sadu band of triangles, gold tassels.
struct MajlisCushion: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)
        ZStack {
            shape.fill(Color(hex: 0x8E1B1B)).offset(y: 10)
            shape.fill(LinearGradient(colors: [Color(hex: 0xF0483E), Color(hex: 0xC92A2A)], startPoint: .top, endPoint: .bottom))
            // the Sadu band along the bottom
            GeometryReader { g in
                let h: CGFloat = 20, y = g.size.height - h - 10, n = Int(g.size.width / 20)
                Path { p in
                    for i in 0..<n {
                        let x = CGFloat(i) * 20 + 4
                        p.move(to: CGPoint(x: x, y: y + h)); p.addLine(to: CGPoint(x: x + 8, y: y)); p.addLine(to: CGPoint(x: x + 16, y: y + h)); p.closeSubpath()
                    }
                }
                .fill(Color(hex: 0x1B1B2A))
                Path { p in
                    for i in 0..<n {
                        let x = CGFloat(i) * 20 + 14
                        p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x + 6, y: y + h * 0.7)); p.addLine(to: CGPoint(x: x + 12, y: y)); p.closeSubpath()
                    }
                }
                .fill(Color(hex: 0xFFF3D6))
            }
            .clipShape(shape)
            shape.fill(LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center)).padding(6)
            shape.strokeBorder(Color(hex: 0x17306E), lineWidth: 5)
        }
        .overlay(alignment: .bottomLeading) { Tassel().offset(x: 10, y: 18) }
        .overlay(alignment: .bottomTrailing) { Tassel().offset(x: -10, y: 18) }
        .shadow(color: .black.opacity(0.25), radius: 8, y: 6)
    }
}

struct Tassel: View {
    var body: some View {
        VStack(spacing: -2) {
            Circle().fill(Theme.gold).frame(width: 12, height: 12)
            Capsule().fill(LinearGradient(colors: [Theme.gold, Theme.goldDeep], startPoint: .top, endPoint: .bottom)).frame(width: 9, height: 20)
        }
        .overlay(VStack(spacing: -2) { Circle().strokeBorder(Color(hex: 0x17306E), lineWidth: 1.5).frame(width: 12, height: 12); Color.clear.frame(height: 20) })
    }
}

/// Slowly turning sun rays behind the logo.
struct SunRays: View {
    @State private var turn = false
    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2), r = size.width / 2, n = 18
            for i in 0..<n {
                let a0 = Double(i) / Double(n) * 2 * .pi, a1 = a0 + .pi / Double(n)
                var p = Path(); p.move(to: c)
                p.addLine(to: CGPoint(x: c.x + cos(a0) * r, y: c.y + sin(a0) * r))
                p.addLine(to: CGPoint(x: c.x + cos(a1) * r, y: c.y + sin(a1) * r))
                p.closeSubpath()
                ctx.fill(p, with: .color(Color(hex: 0xFFE08A).opacity(0.35)))
            }
        }
        .mask(RadialGradient(colors: [.white, .white.opacity(0.5), .clear], center: .center, startRadius: 30, endRadius: 250))
        .rotationEffect(.degrees(turn ? 360 : 0))
        .onAppear { withAnimation(.linear(duration: 60).repeatForever(autoreverses: false)) { turn = true } }
        .allowsHitTesting(false)
    }
}

/// Which room you're in.
struct RoomCard: View {
    let room: Room
    let done: Int
    var body: some View {
        VStack(spacing: 4) {
            Text(room.name).font(Theme.display(28)).foregroundStyle(Theme.ink)
            Text(room.subtitle).font(Theme.body(14, .bold)).foregroundStyle(Theme.ink.opacity(0.7))
        }
        .padding(.horizontal, 30).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.ultraThinMaterial))
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.sand.opacity(0.7)))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.gold.opacity(0.9), lineWidth: 2))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
    }
}

/// A bright streak that sweeps across a button every few seconds.
struct Shine: View {
    @State private var x: CGFloat = -1
    var body: some View {
        GeometryReader { g in
            LinearGradient(colors: [.clear, .white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: 60).rotationEffect(.degrees(20))
                .offset(x: x * (g.size.width + 120) - 60)
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.2).delay(0.8).repeatForever(autoreverses: false).delay(2)) { x = 1.2 } }
    }
}

struct HomeTile: View {
    let emoji: String, title: String, badge: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(emoji).font(.system(size: 34))
                Text(title).font(Theme.body(13, .heavy)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity).frame(height: 78)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.sand))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.night, lineWidth: 3))
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.sandDeep).overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.night, lineWidth: 3)).offset(y: 5))
            .overlay(alignment: .topTrailing) {
                if badge {
                    Text("!").font(Theme.body(16, .heavy)).foregroundStyle(.white).frame(width: 26, height: 26)
                        .background(Circle().fill(Theme.red)).overlay(Circle().strokeBorder(Theme.night, lineWidth: 2)).offset(x: 6, y: -6)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct GiftPopup: View {
    let amount: Int
    let done: () -> Void
    @State private var open = false
    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea().onTapGesture(perform: done)
            Confetti(go: true).ignoresSafeArea().allowsHitTesting(false)
            VStack(spacing: 10) {
                Text("🎁").font(.system(size: 110)).scaleEffect(open ? 1 : 0.4).rotationEffect(.degrees(open ? 0 : -20))
                StrokeText(text: t("هدية اليوم!", "Daily gift!"), size: 46, fill: Theme.gold, width: 4)
                HStack(spacing: 8) {
                    StrokeText(text: "+\(ar(amount))", size: 44)
                    CoinIcon().frame(width: 44, height: 44)
                }
                .environment(\.layoutDirection, .leftToRight)
                Text(t("ارجع بكرة لهدية أكبر 🔥", "Come back tomorrow for a bigger gift 🔥")).font(Theme.body(18, .heavy)).foregroundStyle(.white)
                Button(action: done) { StrokeText(text: t("يا سلام!", "Awesome!"), size: 28) }.buttonStyle(GameButtonStyle()).frame(width: 220)
            }
        }
        .onAppear { withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) { open = true } }
    }
}

struct SettingsSheet: View {
    @AppStorage("soundOff") private var soundOff = false
    @AppStorage("musicOff") private var musicOff = false
    @AppStorage("hapticsOff") private var hapticsOff = false
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRestart = false
    /// TestFlight (and simulator) builds only: never shown in the App Store version.
    private var isTestBuild: Bool {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }
    var body: some View {
        VStack(spacing: 16) {
            Ribbon(text: t("الإعدادات", "Settings"), size: 32).padding(.top, 24)
            VStack(spacing: 0) {
                SettingRow(icon: "speaker.wave.2.fill", color: Color(hex: 0x2F7BEA), title: t("الأصوات", "Sounds"),
                           on: Binding(get: { !soundOff }, set: { soundOff = !$0 }))
                Divider().overlay(Theme.sandDeep)
                SettingRow(icon: "music.note", color: Theme.plum, title: t("الموسيقى", "Music"),
                           on: Binding(get: { !musicOff }, set: { musicOff = !$0; if $0 { Sound.shared.startMusic() } else { Sound.shared.stopMusic() } }))
                Divider().overlay(Theme.sandDeep)
                SettingRow(icon: "iphone.radiowaves.left.and.right", color: Theme.greenDeep, title: t("الاهتزاز", "Vibration"),
                           on: Binding(get: { !hapticsOff }, set: { hapticsOff = !$0 }))
                Divider().overlay(Theme.sandDeep)
                LanguageRow()
                if Ads.shared.needsPrivacyChoices {
                    Button { Ads.shared.showPrivacyChoices() } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "hand.raised.fill").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(Circle().fill(LinearGradient(colors: [Theme.teal.opacity(0.85), Theme.teal], startPoint: .top, endPoint: .bottom)))
                            Text(t("خيارات الخصوصية", "Privacy choices")).font(Theme.body(20, .heavy)).foregroundStyle(Theme.ink)
                            Spacer()
                        }
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white.opacity(0.75)))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.sandDeep, lineWidth: 2))
            if isTestBuild {
                Button { confirmRestart = true } label: {
                    Label(t("ابدأ من المستوى ١ (تست فلايت)", "Start again from level 1 (TestFlight)"), systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Theme.teal.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
                }
                .confirmationDialog(t("يرجع كل شي من الصفر: المستويات والعملات والمساعدات", "Resets everything: levels, coins and boosters"), isPresented: $confirmRestart, titleVisibility: .visible) {
                    Button(t("ابدأ من جديد", "Start over"), role: .destructive) { Progress.shared.reset(); dismiss() }
                    Button(t("إلغاء", "Cancel"), role: .cancel) {}
                }
                // jump to any level to check it (TestFlight only): five levels a row, each with its room's name
                VStack(alignment: .leading, spacing: 8) {
                    Text(t("روح لأي مستوى (تست فلايت)", "Go to any level (TestFlight)")).font(Theme.body(16, .heavy))
                    ScrollView {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                            ForEach(0..<100, id: \.self) { n in
                                Button { Progress.shared.level = n; dismiss() } label: {
                                    VStack(spacing: 0) {
                                        Text(ar(n + 1)).font(Theme.body(15, .heavy))
                                        Text(Rooms.room(forLevel: n).name).font(Theme.body(9, .bold)).lineLimit(1).minimumScaleFactor(0.6)
                                    }
                                    .foregroundStyle(.white).padding(.horizontal, 3)
                                    .frame(maxWidth: .infinity).frame(height: 44)
                                    .background(RoundedRectangle(cornerRadius: 9).fill(Level.isHard(n) ? Theme.red : Theme.teal))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .frame(maxHeight: 260)
                }
            }
            Spacer()
            Text(t("لملم · نسخة تجريبية", "Lamlim · test version")).font(Theme.body(13)).foregroundStyle(.secondary)
        }
        .font(Theme.body(20, .heavy))
        .tint(Theme.teal)
        .padding(.horizontal, 28)
        .background(
            ZStack {
                LinearGradient(colors: [Theme.sand, Color(hex: 0xF6D9A8)], startPoint: .top, endPoint: .bottom)
                StarPattern(color: Theme.goldDeep.opacity(0.07), spacing: 44)
            }.ignoresSafeArea())
    }
}

/// One settings line: a coloured round icon, the name, and a chunky switch.
/// عربي / English: the game starts in Arabic in the Arab world and English elsewhere; this switches it.
struct LanguageRow: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "globe").font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Circle().fill(LinearGradient(colors: [Theme.teal.opacity(0.85), Theme.teal], startPoint: .top, endPoint: .bottom)))
            Text(t("اللغة", "Language")).font(Theme.body(20, .heavy)).foregroundStyle(Theme.ink)
            Spacer()
            HStack(spacing: 0) {
                pill("عربي", on: !Lang.english) { Lang.set(english: false) }
                pill("English", on: Lang.english) { Lang.set(english: true) }
            }
            .padding(3)
            .background(Capsule().fill(Color(hex: 0xE9DCC4)))
            .environment(\.layoutDirection, .leftToRight)
        }
        .padding(.vertical, 10)
    }
    private func pill(_ text: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Button { guard !on else { return }; Haptics.tap(); action() } label: {
            Text(text).font(Theme.body(15, .heavy)).foregroundStyle(on ? .white : Theme.ink)
                .padding(.horizontal, 12).frame(height: 30)
                .background(Capsule().fill(on ? Theme.green : .clear))
        }
        .buttonStyle(.plain)
    }
}

struct SettingRow: View {
    let icon: String, color: Color, title: String
    @Binding var on: Bool
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Circle().fill(LinearGradient(colors: [color.opacity(0.85), color], startPoint: .top, endPoint: .bottom)))
            Text(title).font(Theme.body(20, .heavy)).foregroundStyle(Theme.ink)
            Spacer()
            Button { withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) { on.toggle() }; Haptics.tap() } label: {
                Capsule().fill(on ? Theme.green : Color(hex: 0xC9B89C))
                    .frame(width: 62, height: 34)
                    .overlay(alignment: on ? .trailing : .leading) {
                        Circle().fill(.white).frame(width: 28, height: 28).padding(3)
                            .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
                    }
                    .overlay(Capsule().strokeBorder(.black.opacity(0.08), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 10)
    }
}
