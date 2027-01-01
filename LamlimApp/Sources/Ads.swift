import SwiftUI

/// Rewarded ads. There is no ad network in the app yet: this shows a stand-in "ad" for a few seconds and then gives the
/// reward, so the whole flow (lock → watch → reward) can be played and tested. Swap `present` for a real rewarded ad
/// (AdMob or similar) once there is an ad account; everything else calls `Ads.shared.rewarded { ... }`.
@MainActor
final class Ads: ObservableObject {
    static let shared = Ads()

    struct Showing: Identifiable { let id = UUID(); let reward: () -> Void }
    @Published var showing: Showing?
    private var placement = "other"

    /// Shows an ad; `reward` runs only if it was watched to the end.
    func rewarded(_ placement: String = "other", _ reward: @escaping () -> Void) {
        Analytics.shared.log("ad_start", str: placement)
        self.placement = placement
        if Demo.args.contains("-noads") { reward(); return }
        withAnimation(.easeOut(duration: 0.2)) { showing = Showing(reward: reward) }
    }

    func finish(watched: Bool) {
        let s = showing
        withAnimation(.easeIn(duration: 0.2)) { showing = nil }
        Analytics.shared.log("ad_done", num: watched ? 1 : 0, str: placement)
        if watched { s?.reward() }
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
