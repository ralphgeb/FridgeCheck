import SwiftUI

@main
struct LamlimApp: App {
    var body: some Scene {
        WindowGroup { LangRoot() }
    }
}

/// Rebuilds everything when the language changes in settings.
struct LangRoot: View {
    @AppStorage("lang") private var lang = ""
    @Environment(\.scenePhase) private var phase
    var body: some View {
        Root()
            .environment(\.layoutDirection, Lang.direction)
            .environment(\.locale, Lang.locale)
            .preferredColorScheme(.light)
            .statusBarHidden()
            .id(lang)
            .onChange(of: phase, initial: true) { _, p in
                if p == .active { Analytics.shared.began(); Ads.shared.start() } else if p == .background { Analytics.shared.ended() }
            }
    }
}

struct Root: View {
    enum Screen: Equatable { case home, game(Int, Int) }      // level, attempt (a new attempt rebuilds the game)
    @State private var screen: Screen = .home
    @State private var attempt = 0
    @ObservedObject private var shop = Shop.shared

    var body: some View {
        ZStack {
            switch screen {
            case .home:
                HomeView(onPlay: { play($0) }).transition(.opacity)
                    .onAppear { Level.prepare(Progress.shared.level) }
            case .game(let lv, let a):
                GameScreen(model: Demo.model(for: lv), onHome: { go(.home) },
                           onNext: { play(Progress.shared.level) }, onRetry: { play(lv) })
                    .id("\(lv)-\(a)")
                    .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
            }
            if shop.open { CoinStore().transition(.opacity.combined(with: .scale(scale: 0.92))).zIndex(50) }
            AdOverlay().zIndex(60)
            NoAdNote().zIndex(61)
        }
        .onAppear {
            if Demo.args.contains("-store") { shop.open = true }
            if let a = Demo.value("-check"), let b = Demo.value("-to") { LevelCheck.run(a, b); exit(0) }
            if let a = Demo.value("-dump"), let b = Demo.value("-to") { LevelCheck.dump(a, b); exit(0) }
            Sound.shared.start()
            if let lv = Demo.startLevel { screen = .game(lv, 0) }
        }
    }

    private func play(_ level: Int) {
        Analytics.shared.log("level_start", level: level + 1, str: Rooms.room(forLevel: level).art)
        attempt += 1
        go(.game(level, attempt))
    }
    private func go(_ s: Screen) { withAnimation(.easeInOut(duration: 0.3)) { screen = s } }
}

/// Launch arguments for screenshots and testing:
/// -level N (open level N, 1-based) · -autoplay K (play K moves) · -fill (play until one item is left)
/// -win / -lose (show the end panels) · -reset (fresh progress) · -setLevel N (home shows level N)
enum Demo {
    static let args = ProcessInfo.processInfo.arguments
    static func value(_ key: String) -> Int? {
        guard let i = args.firstIndex(of: key), args.count > i + 1 else { return nil }
        return Int(args[i + 1])
    }
    static var startLevel: Int? {
        if args.contains("-reset") { Progress.shared.reset() }
        if let n = value("-setLevel") { Progress.shared.level = n - 1 }
        return value("-level").map { $0 - 1 }
    }

    @MainActor static func model(for level: Int) -> GameModel {
        let m = GameModel(level: Level.make(level))
        if let k = value("-autoplay") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { m.autoplay(k) } }
        if args.contains("-blocked") { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { m.demoBlocked() } }
        if args.contains("-win") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { m.autoplay(400, every: 0.05) }
        }
        if args.contains("-lose") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                m.blunder(12)
            }
        }
        if args.contains("-pause") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { m.state = .paused } }
        if args.contains("-ad") { DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { m.unlockBasket() } }
        if args.contains("-unlock") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { m.unlockBasket(); m.unlockTraySpace() } }
        return m
    }
}
