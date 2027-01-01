import SwiftUI
import GoogleMobileAds
import UserMessagingPlatform

/// Rewarded ads through Google AdMob, one ad unit per placement so the dashboard and AdMob show which one earns.
/// Xcode and TestFlight copies always get Google's test ads (tapping your own live ads can get the account banned).
/// The stand-in countdown below is only for the simulator screenshots (`-ad`) and when no ad can be had.
@MainActor
final class Ads: NSObject, ObservableObject, FullScreenContentDelegate {
    static let shared = Ads()

    /// Lamlim is for a general 12+ audience (Ralph's choice): ads are not tagged child-directed, Google's consent form
    /// is shown where the law needs it, and ads are still family-safe (G) and never personalised.
    /// Set to true to tag every request child-directed / under the age of consent instead.
    static let forKids = false

    static let appID = "ca-app-pub-2191867800888189~6748462784"
    static let units: [String: String] = [
        "rescue": "ca-app-pub-2191867800888189/7420691257",
        "tray_space": "ca-app-pub-2191867800888189/4331493484",
        "basket": "ca-app-pub-2191867800888189/7079635274",
        "coins": "ca-app-pub-2191867800888189/5724466207",
    ]
    static let testUnit = "ca-app-pub-3940256099942544/1712485313"   // Google's test rewarded ad

    static let useTestAds: Bool = {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }()
    static var stubOnly: Bool {
        let a = Demo.args
        return a.contains("-ad") || a.contains("-check") || a.contains("-dump") || a.contains("-autoplay")
    }

    struct Showing: Identifiable { let id = UUID(); let reward: () -> Void }
    @Published var showing: Showing?        // the stand-in
    @Published var noAd = false             // "no ad right now" note
    private var placement = "other"
    private var started = false
    private var loaded: [String: RewardedAd] = [:]
    private var loading: Set<String> = []
    private var pendingReward: (() -> Void)?
    private var earned = false

    private func unit(_ placement: String) -> String { Self.useTestAds ? Self.testUnit : (Self.units[placement] ?? Self.units["coins"]!) }

    /// Called once at launch: consent (if needed), then the SDK, then the first ads are loaded.
    func start() {
        guard !started, !Self.stubOnly, !Demo.args.contains("-noads") else { return }
        started = true
        let cfg = MobileAds.shared.requestConfiguration
        cfg.maxAdContentRating = .general
        if Self.forKids {
            cfg.tagForChildDirectedTreatment = true
            cfg.tagForUnderAgeOfConsent = true
            begin()
        } else {
            let params = RequestParameters()
            ConsentInformation.shared.requestConsentInfoUpdate(with: params) { _ in
                Task { @MainActor in
                    ConsentForm.loadAndPresentIfRequired(from: Self.topController()) { _ in
                        Task { @MainActor in Ads.shared.begin() }
                    }
                }
            }
        }
    }

    private func begin() {
        if !Self.forKids && !ConsentInformation.shared.canRequestAds { return }
        MobileAds.shared.start { _ in }
        for p in ["rescue", "tray_space", "basket", "coins"] { load(p) }
    }

    private func load(_ placement: String) {
        let key = Self.useTestAds ? "test" : placement
        guard loaded[key] == nil, !loading.contains(key) else { return }
        loading.insert(key)
        let request = Request()
        let extras = Extras(); extras.additionalParameters = ["npa": "1"]   // never personalised
        request.register(extras)
        RewardedAd.load(with: unit(placement), request: request) { [weak self] ad, _ in
            Task { @MainActor in
                guard let self else { return }
                self.loading.remove(key)
                if let ad { ad.fullScreenContentDelegate = self; self.loaded[key] = ad }
            }
        }
    }

    /// Shows an ad; `reward` runs only if it was watched to the end.
    func rewarded(_ placement: String = "other", _ reward: @escaping () -> Void) {
        Analytics.shared.log("ad_start", str: placement)
        self.placement = placement
        if Demo.args.contains("-noads") { reward(); return }
        if Self.stubOnly { withAnimation(.easeOut(duration: 0.2)) { showing = Showing(reward: reward) }; return }
        let key = Self.useTestAds ? "test" : placement
        guard let ad = loaded.removeValue(forKey: key) else {
            Analytics.shared.log("ad_done", num: 0, str: placement + ":none")
            load(placement)
            withAnimation { noAd = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { withAnimation { self.noAd = false } }
            return
        }
        pendingReward = reward; earned = false
        Sound.shared.pauseMusic(true)
        ad.present(from: Self.topController()) { [weak self] in
            Task { @MainActor in self?.earned = true }
        }
    }

    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in self.done() }
    }
    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in self.done() }
    }
    private func done() {
        Sound.shared.pauseMusic(false)
        Analytics.shared.log("ad_done", num: earned ? 1 : 0, str: placement)
        if earned { pendingReward?() }
        pendingReward = nil; earned = false
        load(placement)
    }

    /// The stand-in finishing (screenshots only).
    func finish(watched: Bool) {
        let s = showing
        withAnimation(.easeIn(duration: 0.2)) { showing = nil }
        Analytics.shared.log("ad_done", num: watched ? 1 : 0, str: placement)
        if watched { s?.reward() }
    }

    /// Whether the law needs a "privacy choices" button (Google's consent form, shown again) in settings.
    var needsPrivacyChoices: Bool { !Self.forKids && started && ConsentInformation.shared.privacyOptionsRequirementStatus == .required }
    func showPrivacyChoices() {
        ConsentForm.presentPrivacyOptionsForm(from: Self.topController()) { _ in }
    }

    static func topController() -> UIViewController {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var vc = scene?.windows.first(where: \.isKeyWindow)?.rootViewController ?? scene?.windows.first?.rootViewController ?? UIViewController()
        while let p = vc.presentedViewController { vc = p }
        return vc
    }
}

/// "No ad right now": a small note when none could be loaded (no internet, or none to show).
struct NoAdNote: View {
    @ObservedObject var ads = Ads.shared
    var body: some View {
        if ads.noAd {
            Text(t("ما في إعلان الحين، جرّب بعد شوي", "No ad right now, try again soon"))
                .font(Theme.body(16, .heavy)).foregroundStyle(.white)
                .padding(.horizontal, 18).padding(.vertical, 10)
                .background(Capsule().fill(.black.opacity(0.75)))
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
                .allowsHitTesting(false)
        }
    }
}

/// The stand-in ad: a short countdown, then "collect".
struct AdOverlay: View {
    @ObservedObject var ads = Ads.shared
    @State private var left = 5
    @State private var timer: Timer?

    var body: some View {
        if ads.showing != nil {
            ZStack {
                Color.black.opacity(0.92).ignoresSafeArea()
                VStack(spacing: 18) {
                    HStack {
                        Text(t("إعلان", "Ad")).font(Theme.body(14, .heavy)).foregroundStyle(.white.opacity(0.8))
                            .padding(.horizontal, 10).padding(.vertical, 3)
                            .background(Capsule().fill(.white.opacity(0.15)))
                        Spacer()
                        if left > 0 {
                            Text(ar(left)).font(Theme.body(18, .heavy)).foregroundStyle(.white)
                                .frame(width: 34, height: 34).background(Circle().strokeBorder(.white.opacity(0.6), lineWidth: 2))
                        } else {
                            Button { ads.finish(watched: true) } label: {
                                Image(systemName: "xmark").font(.system(size: 15, weight: .black)).foregroundStyle(.white)
                                    .frame(width: 34, height: 34).background(Circle().fill(.white.opacity(0.2)))
                            }.buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 22)
                    Spacer()
                    Image(systemName: "play.rectangle.fill").font(.system(size: 80)).foregroundStyle(Theme.gold)
                    Text(t("هنا يظهر الإعلان", "Your ad shows here")).font(Theme.display(30)).foregroundStyle(.white)
                    Text(t("بعد ما يخلص تاخذ جائزتك", "When it ends, you get your reward")).font(Theme.body(17, .heavy)).foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Button { ads.finish(watched: true) } label: { StrokeText(text: left > 0 ? t("انتظر \(ar(left))", "Wait \(ar(left))") : t("خذ الجائزة", "Get reward"), size: 26) }
                        .buttonStyle(GameButtonStyle(fill: Theme.green, edge: Theme.greenDeep, height: 60))
                        .disabled(left > 0).opacity(left > 0 ? 0.55 : 1)
                        .frame(width: 260)
                        .padding(.bottom, 40)
                }
                .padding(.top, 20)
            }
            .transition(.opacity)
            .onAppear {
                left = 5
                timer?.invalidate()
                timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
                    Task { @MainActor in
                        if left > 0 { left -= 1 } else { t.invalidate() }
                    }
                }
            }
            .onDisappear { timer?.invalidate() }
        }
    }
}

/// The little "watch an ad" badge used on locked things: a glossy TV with a play sign.
struct AdBadge: View {
    var size: CGFloat = 22
    var body: some View {
        Image(uiImage: UIImage(named: "adbadge.png") ?? UIImage()).resizable().scaledToFit()
            .frame(width: size * 1.25, height: size * 1.15)
    }
}
