import SwiftUI

/// First run: language, then a hands-on tour of what trading is (slices of a company, why
/// prices move, how to read a chart), then practice money, profile, goal and notifications.
struct OnboardingView: View {
    @EnvironmentObject var model: AppModel
    @State private var step = 0
    @State private var name = ""
    @State private var emoji = "🦊"
    @State private var color = 0
    @State private var goal = 20
    @State private var slicesOwned = 0
    @State private var demand = 0.5
    @State private var chartTouched = false

    private let count = 9

    var body: some View {
        VStack(spacing: 0) {
            if step > 0 {
                HStack(spacing: 14) {
                    Button { withAnimation(.spring) { step -= 1 } } label: {
                        Image(systemName: "chevron.backward").font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.ink3)
                    }
                    ProgressBar(progress: Double(step) / Double(count - 1), color: Theme.violet, height: 12)
                }
                .padding(.horizontal, 20).padding(.top, 10)
            }
            ScrollView {
                page
                    .padding(24)
                    .readable(560)
                    .id(step)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 10) {
                Button(action: next) { Text(buttonTitle) }
                    .buttonStyle(BigButton(color: Theme.violet, disabled: !canContinue))
                    .disabled(!canContinue)
                if step == 8 {
                    Button(tr("Not now", "ليس الآن")) { model.state.settings.notify = false; finish() }
                        .font(.rounded(15, .semibold)).foregroundStyle(Theme.ink2)
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 16)
            .readable(560)
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-namiOnboarding"), i + 1 < ProcessInfo.processInfo.arguments.count,
               let s = Int(ProcessInfo.processInfo.arguments[i + 1]) { step = min(count - 1, s) }
        }
    }

    private var buttonTitle: String {
        switch step {
        case 0: tr("Continue", "متابعة")
        case 1: tr("Let's go", "هيا بنا")
        case 8: tr("Turn on morning notes", "فعّل تنبيهات الصباح")
        default: tr("Continue", "متابعة")
        }
    }

    private var canContinue: Bool {
        switch step {
        case 2: slicesOwned > 0
        case 6: !name.trimmingCharacters(in: .whitespaces).isEmpty
        default: true
        }
    }

    private func next() {
        Haptics.tap()
        if step == 6 {
            model.state.profile = Profile(name: name.trimmingCharacters(in: .whitespaces), emoji: emoji, color: color, age: 13)
        }
        if step == 7 { model.state.settings.dailyGoal = goal }
        if step == 8 { model.state.settings.notify = true; finish(); return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { step += 1 }
    }

    private func finish() {
        model.finishOnboarding()
    }

    @ViewBuilder private var page: some View {
        switch step {
        case 0: languagePage
        case 1: welcomePage
        case 2: slicesPage
        case 3: demandPage
        case 4: chartPage
        case 5: moneyPage
        case 6: profilePage
        case 7: goalPage
        default: notifyPage
        }
    }

    // MARK: Pages

    private var languagePage: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 40)
            Logo(size: 110)
            VStack(spacing: 6) {
                Text("Numuu · نُمُوّ").font(.hero).foregroundStyle(Theme.ink)
                Text("Small investor · المستثمر الصغير").font(.rounded(15, .semibold)).foregroundStyle(Theme.ink2)
                Text("Choose your language · اختر لغتك").font(.body2).foregroundStyle(Theme.ink2)
            }
            VStack(spacing: 12) {
                ForEach(Lang.allCases) { l in
                    Button {
                        Haptics.tap()
                        model.setLanguage(l)
                    } label: {
                        HStack {
                            Text(l == .en ? "🇬🇧" : "🇸🇦").font(.title)
                            Text(l.nativeName).font(.rounded(20, .bold)).foregroundStyle(Theme.ink)
                            Spacer()
                            Image(systemName: model.lang == l ? "checkmark.circle.fill" : "circle")
                                .font(.title2).foregroundStyle(model.lang == l ? Theme.violet : Theme.ink3)
                        }
                        .padding(18)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(model.lang == l ? Theme.violet : Theme.line, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var welcomePage: some View {
        VStack(alignment: .leading, spacing: 22) {
            Logo(size: 84).frame(maxWidth: .infinity)
            Text(tr("Learn to invest.\nWith pretend money.", "تعلّم الاستثمار.\nبمال افتراضي."))
                .font(.hero).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 16) {
                bullet("graduationcap.fill", Theme.violet, tr("3-minute lessons", "دروس من ٣ دقائق"), tr("Chapters that build up, with quizzes and homework.", "فصول متدرّجة مع اختبارات وواجبات."))
                bullet("sunrise.fill", Theme.sun, tr("A market that moves every morning", "سوق يتحرك كل صباح"), tr("Read the news, decide, and see what happens.", "اقرأ الأخبار، قرّر، وشاهد ما يحدث."))
                bullet("medal.fill", Theme.coral, tr("Streaks, badges and trophies", "سلاسل وشارات وكؤوس"), tr("Level up from Rookie to Mogul.", "ارتقِ من مبتدئ إلى قطب المال."))
                bullet("lock.shield.fill", Theme.mint, tr("100% safe", "آمن ١٠٠٪"), tr("No real money. Mistakes are free.", "لا مال حقيقي. الأخطاء مجانية."))
            }
        }
    }

    private func bullet(_ s: String, _ c: Color, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            IconTile(symbol: s, color: c, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.h3).foregroundStyle(Theme.ink)
                Text(text).font(.body2).foregroundStyle(Theme.ink2)
            }
        }
    }

    private var slicesPage: some View {
        VStack(alignment: .leading, spacing: 20) {
            Chip(text: tr("What is trading?", "ما هو التداول؟"), symbol: "lightbulb.fill", color: Theme.violet)
            Text(tr("A company is like a pizza", "الشركة مثل البيتزا")).font(.big).foregroundStyle(Theme.ink)
            Text(tr("Big companies cut themselves into millions of slices called shares. Anyone can buy a slice. Trading is just buying and selling those slices.",
                    "الشركات الكبيرة تقسّم نفسها إلى ملايين الشرائح اسمها الأسهم. يستطيع أي شخص شراء شريحة. والتداول هو ببساطة بيع هذه الشرائح وشراؤها."))
                .font(.rounded(18)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            TapPizza(owned: $slicesOwned)
                .frame(maxWidth: .infinity)
            Text(slicesOwned == 0 ? tr("Tap a slice to buy it 👆", "اضغط على شريحة لتشتريها 👆")
                 : tr("You own \(slicesOwned) of 8 slices: \(slicesOwned * 100 / 8)% of SnackWave!", "تملك \(slicesOwned) من ٨ شرائح: \(slicesOwned * 100 / 8)٪ من سناك ويف!"))
                .font(.rounded(16, .bold)).foregroundStyle(slicesOwned == 0 ? Theme.ink2 : Theme.up)
                .frame(maxWidth: .infinity)
        }
    }

    private var demandPage: some View {
        let price = 20 * (0.7 + 0.6 * demand)
        let buyers = Int(1 + demand * 4)
        let sellers = Int(1 + (1 - demand) * 4)
        return VStack(alignment: .leading, spacing: 18) {
            Chip(text: tr("Why prices move", "لماذا تتحرك الأسعار"), symbol: "arrow.up.arrow.down", color: Theme.sky)
            Text(tr("More buyers, higher price", "مشترون أكثر، سعر أعلى")).font(.big).foregroundStyle(Theme.ink)
            Text(tr("Drag the slider. When lots of people want a share, they offer more and the price rises. When everyone wants to sell, it falls.",
                    "حرّك المؤشر. عندما يريد كثيرون سهمًا، يعرضون أكثر فيرتفع السعر. وعندما يريد الجميع البيع، ينخفض."))
                .font(.rounded(18)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 14) {
                Text(Fmt.price(price)).font(.hero).foregroundStyle(price >= 20 ? Theme.up : Theme.down).contentTransition(.numericText())
                LessonVisual(visual: .seesaw(buyers: buyers, sellers: sellers)).id("\(buyers)-\(sellers)")
                HStack {
                    Text(tr("Sellers", "بائعون")).font(.small).foregroundStyle(Theme.down)
                    Slider(value: $demand.animation(.spring), in: 0...1).tint(Theme.violet)
                    Text(tr("Buyers", "مشترون")).font(.small).foregroundStyle(Theme.up)
                }
                .environment(\.layoutDirection, .leftToRight)
            }
            .card()
        }
    }

    private var chartPage: some View {
        let m = MarketEngine.shared
        let pts = m.series("PXL", from: model.today - 90, to: model.today).map { ChartPoint(day: $0.day, value: $0.price) }
        return VStack(alignment: .leading, spacing: 16) {
            Chip(text: tr("Reading a chart", "قراءة الرسم البياني"), symbol: "chart.xyaxis.line", color: Theme.mint)
            Text(tr("The price, over time", "السعر عبر الزمن")).font(.big).foregroundStyle(Theme.ink)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    IconTile(symbol: "gamecontroller.fill", color: Theme.violet, size: 34)
                    Text(tr("Pixel Forge · 3 months", "بيكسل فورج · ٣ أشهر")).font(.h3).foregroundStyle(Theme.ink)
                }
                PriceChart(points: pts, height: 180) { if $0 != nil { chartTouched = true } }
                HStack {
                    Text(tr("← 3 months ago", "← قبل ٣ أشهر")).font(.tiny)
                    Spacer()
                    Text(tr("today →", "اليوم →")).font(.tiny)
                }
                .foregroundStyle(Theme.ink2)
                .environment(\.layoutDirection, .leftToRight)
            }
            .card()
            VStack(alignment: .leading, spacing: 10) {
                tip("arrow.left.and.right", tr("Time runs left to right. Today is on the right.", "الزمن يسير من اليسار إلى اليمين. اليوم على اليمين."))
                tip("arrow.up.and.down", tr("Higher line = higher price.", "خط أعلى = سعر أعلى."))
                tip("paintpalette.fill", tr("Green means it went up over this time, red means down.", "الأخضر يعني أنه ارتفع خلال هذه الفترة، والأحمر يعني أنه انخفض."))
                tip("hand.draw.fill", chartTouched ? tr("Nice! That's how you check any day's price.", "رائع! هكذا تتحقق من سعر أي يوم.") : tr("Try it: drag your finger along the chart.", "جرّب: اسحب إصبعك على الرسم."))
            }
        }
    }

    private func tip(_ s: String, _ t: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: s).foregroundStyle(Theme.violet).frame(width: 22)
            Text(t).font(.rounded(16, .medium)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var moneyPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            Chip(text: tr("Your practice money", "مال التدريب"), symbol: "banknote.fill", color: Theme.sun)
            LessonVisual(visual: .coins)
            Text(tr("Here's N$10,000 to start", "إليك ١٠٬٠٠٠ للبداية")).font(.big).foregroundStyle(Theme.ink)
            Text(tr("Numuu money is pretend: you can't buy it or spend it, so mistakes cost nothing. Finish chapters and homework to earn more.",
                    "مال «نُمُوّ» افتراضي: لا يمكنك شراؤه أو إنفاقه، لذلك الأخطاء لا تكلّف شيئًا. أنهِ الفصول والواجبات لتربح المزيد."))
                .font(.rounded(18)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            LessonVisual(visual: .morning)
            Text(tr("Every morning at 6:00 the market moves. You'll see what happened and why, then choose: buy, sell or hold.",
                    "كل صباح في السادسة يتحرك السوق. سترى ما حدث ولماذا، ثم تختار: تشتري أو تبيع أو تحتفظ."))
                .font(.rounded(16)).foregroundStyle(Theme.ink2).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var profilePage: some View {
        VStack(spacing: 18) {
            Text(tr("Make it yours", "اجعله خاصًا بك")).font(.big).foregroundStyle(Theme.ink)
            AvatarPicker(name: $name, emoji: $emoji, color: $color)
            Text(tr("Just a first name. Numuu never asks for your email or anything else.", "الاسم الأول فقط. «نُمُوّ» لا يطلب بريدك الإلكتروني أو أي شيء آخر."))
                .font(.small).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
        }
    }

    private var goalPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(tr("Pick a daily goal", "اختر هدفًا يوميًا")).font(.big).foregroundStyle(Theme.ink)
            Text(tr("Small and steady wins, in learning and in investing.", "القليل الثابت يفوز، في التعلّم وفي الاستثمار.")).font(.body2).foregroundStyle(Theme.ink2)
            ForEach(goalOptions, id: \.xp) { g in
                Button { Haptics.tap(); goal = g.xp } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(g.title).font(.h3).foregroundStyle(Theme.ink)
                            Text(g.detail).font(.small).foregroundStyle(Theme.ink2)
                        }
                        Spacer()
                        Text("\(g.xp) XP").font(.rounded(15, .bold)).foregroundStyle(goal == g.xp ? Theme.violet : Theme.ink2)
                    }
                    .padding(16)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(goal == g.xp ? Theme.violet : Theme.line, lineWidth: 2))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private struct GoalOption { let xp: Int; let title: String; let detail: String }
    private var goalOptions: [GoalOption] {
        [GoalOption(xp: 10, title: tr("Casual", "خفيف"), detail: tr("1 lesson every day or two", "درس كل يوم أو يومين")),
         GoalOption(xp: 20, title: tr("Regular", "منتظم"), detail: tr("1 lesson a day", "درس يوميًا")),
         GoalOption(xp: 35, title: tr("Serious", "جاد"), detail: tr("2 lessons a day", "درسان يوميًا")),
         GoalOption(xp: 50, title: tr("Intense", "مكثف"), detail: tr("3 lessons a day", "٣ دروس يوميًا"))]
    }

    private var notifyPage: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 20)
            ZStack {
                Circle().fill(Theme.sun.opacity(0.15)).frame(width: 160, height: 160)
                Image(systemName: "bell.badge.fill").font(.system(size: 68)).foregroundStyle(Theme.sun)
            }
            Text(tr("Don't miss the morning move", "لا تفوّت حركة الصباح")).font(.big).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            HStack(alignment: .top, spacing: 12) {
                IconTile(symbol: "gamecontroller.fill", color: Theme.violet, size: 38)
                VStack(alignment: .leading, spacing: 3) {
                    Text("📈 Pixel Forge \(Fmt.pct(0.064))").font(.rounded(15, .bold)).foregroundStyle(Theme.ink)
                    Text(tr("Pixel Forge's new game tops the download charts · What will you do?", "لعبة بيكسل فورج الجديدة تتصدّر قوائم التنزيل · ماذا ستفعل؟"))
                        .font(.rounded(14)).foregroundStyle(Theme.ink2)
                }
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 12, y: 6)
            Text(tr("One note each morning with the biggest move and why. That's it.", "تنبيه واحد كل صباح بأكبر تحرك وسببه. هذا كل شيء."))
                .font(.body2).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
        }
    }
}

struct Logo: View {
    var size: CGFloat = 90
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(Theme.brandGradient)
            .frame(width: size, height: size)
            .overlay {
                // Numuu's mark: two solid "u"s side by side, like two front teeth.
                HStack(spacing: size * 0.04) {
                    ToothShape().fill(.white)
                    ToothShape().fill(.white)
                }
                .frame(width: size * 0.53, height: size * 0.37)
                .offset(y: size * 0.01)
                .shadow(color: Theme.indigo.opacity(0.35), radius: size * 0.03, y: size * 0.02)
                .environment(\.layoutDirection, .leftToRight)
            }
            .shadow(color: Theme.violet.opacity(0.4), radius: size * 0.15, y: size * 0.08)
    }
}

/// A filled "u": soft top corners and a fully round bottom.
struct ToothShape: Shape {
    func path(in r: CGRect) -> Path {
        let R = r.width / 2
        let c = r.width * 0.18
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + c))
        p.addQuadCurve(to: CGPoint(x: r.minX + c, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + c), control: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - R))
        p.addArc(center: CGPoint(x: r.midX, y: r.maxY - R), radius: R, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        p.closeSubpath()
        return p
    }
}

/// Tap slices to "buy" them.
struct TapPizza: View {
    @Binding var owned: Int
    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let a = Double(i) / 8 * 360 - 90
                let b = Double(i + 1) / 8 * 360 - 90
                let mid = (a + b) / 2 * .pi / 180
                let mine = i < owned
                PizzaSlice(start: .degrees(a), end: .degrees(b))
                    .fill(mine ? AnyShapeStyle(Theme.mintGradient) : AnyShapeStyle(i % 2 == 0 ? Theme.sun : Theme.tangerine))
                    .overlay(PizzaSlice(start: .degrees(a), end: .degrees(b)).stroke(Theme.bg, lineWidth: 3))
                    .offset(x: mine ? cos(mid) * 12 : 0, y: mine ? sin(mid) * 12 : 0)
                    .onTapGesture {
                        Haptics.success()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { owned = min(8, max(owned, i + 1)) }
                    }
            }
            VStack(spacing: 2) {
                Image(systemName: "takeoutbag.and.cup.and.straw.fill").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.tangerine)
                Text("SnackWave").font(.tiny).foregroundStyle(Theme.ink)
            }
            .padding(14)
            .background(Theme.card, in: Circle())
            .allowsHitTesting(false)
        }
        .frame(width: 230, height: 230)
        .environment(\.layoutDirection, .leftToRight)
    }
}

private struct PizzaSlice: Shape {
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
