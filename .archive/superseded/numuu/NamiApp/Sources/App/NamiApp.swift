import SwiftUI

@main
struct NamiApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environment(\.layoutDirection, model.lang.isRTL ? .rightToLeft : .leftToRight)
                .environment(\.locale, model.lang.locale)
                .preferredColorScheme(scheme)
                .tint(Theme.violet)
                .id(model.lang)     // rebuild every screen in the new language
                .onChange(of: phase) { _, p in if p == .active { model.refresh() } }
        }
    }

    private var scheme: ColorScheme? {
        // screenshots: -namiTheme dark|light
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-namiTheme"), i + 1 < a.count { return a[i + 1] == "dark" ? .dark : .light }
        return switch model.state.settings.appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        Group {
            if model.state.onboarded {
                MainTabs()
            } else {
                OnboardingView()
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.35), value: model.state.onboarded)
        .onAppear { model.refresh() }
    }
}

struct MainTabs: View {
    @EnvironmentObject var model: AppModel
    // screenshots: -namiLesson 2.3 opens a lesson, -namiCompany PXL a company, -namiCard 2 a card in it
    @State private var shotLesson: Lesson?
    @State private var shotCompany: Company?

    var body: some View {
        TabView(selection: $model.selectedTab) {
            TodayView()
                .tabItem { Label(tr("Today", "اليوم"), systemImage: "sun.max.fill") }.tag(0)
            LearnView()
                .tabItem { Label(tr("Learn", "تعلّم"), systemImage: "graduationcap.fill") }.tag(1)
            MarketView()
                .tabItem { Label(tr("Market", "السوق"), systemImage: "chart.line.uptrend.xyaxis") }.tag(2)
            PortfolioView()
                .tabItem { Label(tr("Portfolio", "محفظتي"), systemImage: "briefcase.fill") }.tag(3)
            ProfileView()
                .tabItem { Label(tr("Me", "أنا"), systemImage: "person.crop.circle.fill") }.tag(4)
        }
        .overlay {
            if let b = model.celebrate.first {
                BadgeCelebration(badge: b) { model.celebrate.removeFirst() }
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    .zIndex(10)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: model.celebrate.first?.id)
        .fullScreenCover(item: $shotLesson) { LessonPlayer(lesson: $0) }
        .sheet(item: $shotCompany) { c in NavigationStack { CompanyView(company: c) } }
        .onAppear {
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-namiLesson"), i + 1 < a.count { shotLesson = Curriculum.lesson(a[i + 1]) }
            if let i = a.firstIndex(of: "-namiCompany"), i + 1 < a.count { shotCompany = Market.company(a[i + 1]) }
        }
    }
}

struct BadgeCelebration: View {
    let badge: Badge
    let done: () -> Void
    @State private var pop = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea().onTapGesture(perform: done)
            Confetti().ignoresSafeArea()
            VStack(spacing: 16) {
                Text(badge.kind == .trophy ? tr("New trophy!", "كأس جديدة!") : tr("Badge unlocked!", "شارة جديدة!"))
                    .font(.rounded(15, .bold)).foregroundStyle(Theme.ink2)
                BadgeMedal(badge: badge, earned: true, size: 120)
                    .scaleEffect(pop ? 1 : 0.4)
                    .rotationEffect(.degrees(pop ? 0 : -20))
                Text(badge.title.s).font(.big).foregroundStyle(Theme.ink)
                Text(badge.how.s).font(.body2).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
                Button(tr("Awesome", "رائع"), action: done).buttonStyle(BigButton(color: badge.color))
            }
            .padding(24)
            .frame(maxWidth: 340)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .padding(24)
        }
        .onAppear {
            Haptics.success()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { pop = true }
        }
    }
}
