import SwiftUI

/// Rewarded ads. There is no ad network in the app yet: this shows a stand-in "ad" for a few seconds and then gives the
/// reward, so the whole flow (lock → watch → reward) can be played and tested. Swap `present` for a real rewarded ad
/// (AdMob or similar) once there is an ad account; everything else calls `Ads.shared.rewarded { ... }`.
@MainActor
final class Ads: ObservableObject {
    static let shared = Ads()

    struct Showing: Identifiable { let id = UUID(); let reward: () -> Void }
    @Published var showing: Showing?

    /// Shows an ad; `reward` runs only if it was watched to the end.
    func rewarded(_ reward: @escaping () -> Void) {
        if Demo.args.contains("-noads") { reward(); return }
        withAnimation(.easeOut(duration: 0.2)) { showing = Showing(reward: reward) }
    }

    func finish(watched: Bool) {
        let s = showing
        withAnimation(.easeIn(duration: 0.2)) { showing = nil }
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
                        Text("إعلان").font(Theme.body(14, .heavy)).foregroundStyle(.white.opacity(0.8))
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
                    Text("هنا يظهر الإعلان").font(Theme.display(30)).foregroundStyle(.white)
                    Text("بعد ما يخلص تاخذ جائزتك").font(Theme.body(17, .heavy)).foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Button { ads.finish(watched: true) } label: { StrokeText(text: left > 0 ? "انتظر \(ar(left))" : "خذ الجائزة", size: 26) }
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

/// The little "watch an ad" badge used on locked things.
struct AdBadge: View {
    var size: CGFloat = 22
    var body: some View {
        Image(systemName: "play.fill").font(.system(size: size * 0.45, weight: .black)).foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(Color(hex: 0x2F7BEA)))
            .overlay(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).strokeBorder(Theme.night, lineWidth: 1.5))
    }
}
