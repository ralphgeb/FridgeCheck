import SwiftUI

/// The first thing anyone sees: four swipeable landing pages with drawn illustrations, a
/// language switch, and one button. Everything is drawn in SwiftUI (no image files), so it stays
/// sharp on every iPhone and iPad and needs no translation of pictures.
struct LandingView: View {
    @EnvironmentObject var model: AppModel
    @Binding var page: Int
    let start: () -> Void

    private struct Slide { let title: String; let text: String; let tint: Color }
    private var slides: [Slide] {
        [Slide(title: tr("Grow your money brain", "نمِّ عقلك المالي"),
               text: tr("Learn to invest with N$10,000 of pretend money. Real skills, zero risk.",
                        "تعلّم الاستثمار بـ١٠٬٠٠٠ من المال الافتراضي. مهارات حقيقية بلا أي مخاطرة."),
               tint: Theme.violet),
         Slide(title: tr("The market moves every morning", "السوق يتحرك كل صباح"),
               text: tr("Wake up to the news, see why prices moved, then decide: buy, sell or hold.",
                        "استيقظ على الأخبار، واعرف لماذا تحركت الأسعار، ثم قرّر: تشتري أو تبيع أو تحتفظ."),
               tint: Theme.sun),
         Slide(title: tr("3-minute lessons that level you up", "دروس من ٣ دقائق ترفع مستواك"),
               text: tr("Eight chapters, from \"what is a share?\" to building your own fund. Streaks, badges and trophies on the way.",
                        "ثمانية فصول، من «ما هو السهم؟» إلى بناء صندوقك الخاص. مع سلاسل وشارات وكؤوس على الطريق."),
               tint: Theme.mint),
         Slide(title: tr("100% pretend money", "مال افتراضي ١٠٠٪"),
               text: tr("No bank, no card, no email. Mistakes are free, and that's how you learn.",
                        "لا بنك ولا بطاقة ولا بريد إلكتروني. الأخطاء مجانية، وهكذا تتعلّم."),
               tint: Theme.sky)]
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            TabView(selection: $page) {
                ForEach(slides.indices, id: \.self) { i in
                    slideView(i).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            dots.padding(.vertical, 14)
            VStack(spacing: 10) {
                Button {
                    Haptics.tap()
                    if page < slides.count - 1 { withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { page += 1 } } else { start() }
                } label: {
                    Text(page < slides.count - 1 ? tr("Next", "التالي") : tr("Get started", "لنبدأ"))
                }
                .buttonStyle(BigButton(color: Theme.violet))
                Button(page < slides.count - 1 ? tr("Skip", "تخطَّ") : " ") { start() }
                    .font(.rounded(15, .semibold)).foregroundStyle(Theme.ink2)
                    .disabled(page == slides.count - 1)
            }
            .padding(.horizontal, 24).padding(.bottom, 12)
            .readable(520)
        }
        .background {
            // a soft wash of the current slide's colour at the top of the screen
            LinearGradient(colors: [Theme.tint(slides[page].tint, 0.16), Theme.bg], startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.4), value: page)
        }
        .background(Theme.bg.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Logo(size: 34)
            Text(tr("Numuu", "نُمُوّ")).font(.rounded(20, .bold)).foregroundStyle(Theme.ink)
            Spacer()
            HStack(spacing: 0) {
                ForEach(Lang.allCases) { l in
                    Button {
                        Haptics.tap()
                        model.setLanguage(l)
                    } label: {
                        Text(l == .en ? "EN" : "عربي")
                            .font(.rounded(13, .bold))
                            .foregroundStyle(model.lang == l ? .white : Theme.ink2)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(model.lang == l ? Theme.violet : .clear, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Theme.card, in: Capsule())
            .shadow(color: Theme.shadow.opacity(0.06), radius: 8, y: 3)
            .environment(\.layoutDirection, .leftToRight)
        }
        .padding(.horizontal, 20).padding(.top, 8)
    }

    private func slideView(_ i: Int) -> some View {
        let s = slides[i]
        return VStack(spacing: 22) {
            Spacer(minLength: 4)
            Group {
                switch i {
                case 0: ArtGrow()
                case 1: ArtMorning()
                case 2: ArtPath()
                default: ArtSafe()
                }
            }
            .frame(width: 320, height: 320)
            .environment(\.layoutDirection, .leftToRight)
            VStack(spacing: 10) {
                Text(s.title).font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Text(s.text).font(.rounded(17)).foregroundStyle(Theme.ink2)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 28)
            .readable(520)
            Spacer(minLength: 4)
        }
    }

    private var dots: some View {
        HStack(spacing: 7) {
            ForEach(slides.indices, id: \.self) { i in
                Capsule().fill(i == page ? Theme.violet : Theme.ink3.opacity(0.35))
                    .frame(width: i == page ? 22 : 7, height: 7)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: page)
    }
}

// MARK: - Illustration pieces

/// Gently bobs up and down forever, each piece on its own rhythm.
struct Floating: ViewModifier {
    var amount: CGFloat = 6
    var duration: Double = 2.4
    var delay: Double = 0
    @State private var up = false
    func body(content: Content) -> some View {
        content
            .offset(y: up ? -amount : amount)
            .onAppear {
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true).delay(delay)) { up = true }
            }
    }
}

extension View {
    func floating(_ amount: CGFloat = 6, duration: Double = 2.4, delay: Double = 0) -> some View {
        modifier(Floating(amount: amount, duration: duration, delay: delay))
    }
}

/// A shiny gold practice coin.
struct Coin: View {
    var size: CGFloat = 54
    var body: some View {
        ZStack {
            Circle().fill(Color(hex: 0xE69A00)).offset(y: size * 0.06)
            Circle().fill(LinearGradient(colors: [Color(hex: 0xFFD966), Color(hex: 0xFFB928)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(Color(hex: 0xFFF1BF).opacity(0.9), lineWidth: size * 0.05).padding(size * 0.12)
            Text("N$").font(.system(size: size * 0.3, weight: .heavy, design: .rounded)).foregroundStyle(Color(hex: 0xB87400))
        }
        .frame(width: size, height: size)
    }
}

/// A soft round blob behind each illustration.
struct Blob: View {
    let color: Color
    var body: some View {
        ZStack {
            Circle().fill(Theme.tint(color, 0.16)).frame(width: 290, height: 290)
            Circle().fill(Theme.tint(color, 0.12)).frame(width: 200, height: 200).offset(x: 70, y: -60)
        }
    }
}

/// A small floating white bubble with a coloured symbol.
struct Bubble: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 50
    var body: some View {
        Circle().fill(Theme.card)
            .frame(width: size, height: size)
            .overlay(Image(systemName: symbol).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(color))
            .shadow(color: Theme.shadow.opacity(0.12), radius: 10, y: 5)
    }
}

/// A small floating white label.
struct FloatTag: View {
    let text: String
    var color: Color = Theme.up
    var symbol: String? = nil
    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).font(.system(size: 11, weight: .bold)) }
            Text(text).font(.rounded(13, .bold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 11).padding(.vertical, 7)
        .background(Theme.card, in: Capsule())
        .shadow(color: Theme.shadow.opacity(0.12), radius: 8, y: 4)
    }
}

// 1. A practice account card growing, with coins and a sprout.
struct ArtGrow: View {
    var body: some View {
        ZStack {
            Blob(color: Theme.violet)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Logo(size: 22)
                    Text(tr("Practice money", "مال التدريب")).font(.rounded(12, .semibold)).foregroundStyle(Theme.ink2)
                }
                Text("N$10,000").font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                ZStack(alignment: .bottom) {
                    LinePath(values: [3, 4, 3.6, 5, 4.6, 6.2, 5.8, 7.5, 8.6], progress: 1)
                        .stroke(Theme.violet, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }
                .frame(height: 62)
            }
            .padding(18)
            .frame(width: 210)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: Theme.shadow.opacity(0.14), radius: 20, y: 10)
            .rotationEffect(.degrees(-4))
            .floating(5, duration: 3)

            Coin(size: 58).offset(x: -118, y: 86).floating(8, duration: 2.2)
            Coin(size: 40).offset(x: -136, y: 18).floating(6, duration: 2.8, delay: 0.4)
            Coin(size: 46).offset(x: 122, y: -112).floating(7, duration: 2.5, delay: 0.2)
            FloatTag(text: "+3.2%", color: Theme.up, symbol: "arrow.up.right").offset(x: 106, y: 96).floating(5, duration: 2.6, delay: 0.3)
            Bubble(symbol: "leaf.fill", color: Theme.mint, size: 54).offset(x: -96, y: -116).floating(6, duration: 3.1, delay: 0.5)
            Image(systemName: "sparkle").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.sun).offset(x: 140, y: 30)
        }
    }
}

// 2. The sun comes up over the market with the morning's news.
struct ArtMorning: View {
    var body: some View {
        ZStack {
            Blob(color: Theme.sun)
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0xFFD45C), Theme.tangerine], startPoint: .top, endPoint: .bottom))
                .frame(width: 150, height: 150)
                .offset(y: -70)
                .shadow(color: Theme.sun.opacity(0.45), radius: 30)
            ForEach(0..<8, id: \.self) { i in
                Capsule().fill(Theme.sun.opacity(0.55))
                    .frame(width: 6, height: 22)
                    .offset(y: -108)
                    .rotationEffect(.degrees(Double(i) * 45 - 90 + 22.5), anchor: .center)
                    .offset(y: -70)
            }
            Capsule().fill(Theme.card).frame(width: 74, height: 26).offset(x: -110, y: -120).floating(4, duration: 3.5)
            Capsule().fill(Theme.card).frame(width: 54, height: 20).offset(x: 118, y: -40).floating(4, duration: 3.0, delay: 0.6)

            VStack(spacing: 10) {
                newsCard("gamecontroller.fill", Theme.violet, tr("Pixel Forge's new game is a hit", "لعبة بيكسل فورج الجديدة تنجح"), 0.064)
                    .rotationEffect(.degrees(-3))
                    .floating(4, duration: 2.8)
                newsCard("cart.fill", Theme.mint, tr("FreshBasket opens 15 stores", "فريش باسكت تفتح ١٥ متجرًا"), 0.031)
                    .rotationEffect(.degrees(2))
                    .offset(x: 18)
                    .floating(4, duration: 3.2, delay: 0.4)
            }
            .offset(y: 70)
        }
    }

    private func newsCard(_ symbol: String, _ color: Color, _ title: String, _ move: Double) -> some View {
        HStack(spacing: 10) {
            IconTile(symbol: symbol, color: color, size: 36)
            Text(title).font(.rounded(13, .semibold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            ChangePill(change: move)
        }
        .padding(10)
        .frame(width: 250)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Theme.shadow.opacity(0.12), radius: 14, y: 6)
    }
}

// 3. A winding path of lessons with a streak and a badge.
struct ArtPath: View {
    var body: some View {
        ZStack {
            Blob(color: Theme.mint)
            Path { p in
                p.move(to: CGPoint(x: 110, y: 40))
                p.addCurve(to: CGPoint(x: 200, y: 130), control1: CGPoint(x: 210, y: 40), control2: CGPoint(x: 220, y: 90))
                p.addCurve(to: CGPoint(x: 120, y: 210), control1: CGPoint(x: 180, y: 170), control2: CGPoint(x: 110, y: 170))
                p.addCurve(to: CGPoint(x: 190, y: 285), control1: CGPoint(x: 130, y: 250), control2: CGPoint(x: 160, y: 270))
            }
            .stroke(Theme.mint.opacity(0.5), style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [2, 12]))
            .frame(width: 320, height: 320)

            stone("crown.fill", Theme.sun).position(x: 110, y: 40)
            stone("checkmark", Theme.mint).position(x: 200, y: 130)
            ZStack {
                Circle().strokeBorder(Theme.violet.opacity(0.3), lineWidth: 6).frame(width: 86, height: 86)
                stone("chart.pie.fill", Theme.violet)
            }
            .floating(4, duration: 1.6)
            .position(x: 120, y: 210)
            stone("lock.fill", Theme.ink3, locked: true).position(x: 190, y: 285)

            FloatTag(text: "12", color: Theme.tangerine, symbol: "flame.fill").position(x: 262, y: 60).floating(5, duration: 2.6)
            FloatTag(text: "+15 XP", color: Theme.violet).position(x: 50, y: 130).floating(5, duration: 2.9, delay: 0.3)
            BadgeMedal(badge: Badges.all.first!, earned: true, size: 62).position(x: 262, y: 222).floating(6, duration: 3.1, delay: 0.5)
        }
        .frame(width: 320, height: 320)
    }

    private func stone(_ symbol: String, _ color: Color, locked: Bool = false) -> some View {
        ZStack {
            Circle().fill(locked ? Theme.card2.mix(.black, 0.06) : color.mix(.black, 0.12)).offset(y: 4)
            Circle().fill(locked ? Theme.card2 : color)
            Image(systemName: symbol).font(.system(size: 24, weight: .semibold)).foregroundStyle(locked ? Theme.ink3 : .white)
        }
        .frame(width: 64, height: 64)
    }
}

// 4. A big safe shield: pretend money only.
struct ArtSafe: View {
    var body: some View {
        ZStack {
            Blob(color: Theme.sky)
            Circle().fill(Theme.card).frame(width: 170, height: 170)
                .shadow(color: Theme.shadow.opacity(0.12), radius: 24, y: 10)
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 92, weight: .semibold))
                .foregroundStyle(LinearGradient(colors: [Theme.sky, Theme.violet], startPoint: .topLeading, endPoint: .bottomTrailing))
                .floating(4, duration: 3)
            Coin(size: 50).offset(x: -112, y: -78).floating(7, duration: 2.4)
            Coin(size: 38).offset(x: 120, y: 96).floating(6, duration: 2.9, delay: 0.3)
            Bubble(symbol: "lock.fill", color: Theme.violet, size: 50).offset(x: 118, y: -90).floating(6, duration: 2.7, delay: 0.2)
            Bubble(symbol: "heart.fill", color: Theme.coral, size: 44).offset(x: -120, y: 92).floating(5, duration: 3.2, delay: 0.5)
            FloatTag(text: tr("No real money", "لا مال حقيقي"), color: Theme.sky, symbol: "checkmark").offset(y: 128).floating(4, duration: 2.5, delay: 0.1)
        }
    }
}
