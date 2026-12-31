import SwiftUI

/// Home: the room you're tidying, clean and calm, with a big button to play.
struct HomeView: View {
    @ObservedObject var progress = Progress.shared
    var onPlay: (Int) -> Void
    @State private var gift: Int?
    @State private var settings = false
    @State private var bob = false

    var body: some View {
        let room = Rooms.room(forLevel: progress.level)
        ZStack {
            GeometryReader { g in
                let (img, info) = ArtStore.shared.room(room.art)
                let k = g.size.height / info.h
                Image(uiImage: img).resizable()
                    .frame(width: info.w * k, height: info.h * k)
                    .position(x: g.size.width / 2, y: g.size.height / 2)
            }
            .ignoresSafeArea()
            LinearGradient(colors: [.black.opacity(0.25), .clear, .clear, .black.opacity(0.35)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea().allowsHitTesting(false)

            VStack(spacing: 12) {
                HStack {
                    Button { withAnimation(.spring(response: 0.3)) { Shop.shared.open = true } } label: { CoinPill(coins: progress.coins, plus: true) }.buttonStyle(.plain)
                    Spacer()
                    Button { settings = true } label: {
                        Image(systemName: "gearshape.fill").font(.system(size: 22, weight: .black)).foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x3AA0FF), Color(hex: 0x1C63D6)], startPoint: .top, endPoint: .bottom)))
                            .overlay(Circle().strokeBorder(Color(hex: 0x0E3A8A), lineWidth: 2.5))
                    }.buttonStyle(.plain)
                }
                .padding(.horizontal, 18)

                VStack(spacing: -16) {
                    StrokeText(text: "لملم", size: 104, fill: Theme.gold, width: 5)
                        .rotationEffect(.degrees(bob ? -2 : 2))
                    StrokeText(text: "رتّب الفوضى!", size: 26, width: 2.5)
                }

                Spacer()

                VStack(spacing: 2) {
                    Text(room.name).font(Theme.display(30)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 3, y: 2)
                    Text(room.subtitle).font(Theme.body(16, .heavy)).foregroundStyle(.white.opacity(0.95))
                        .shadow(color: .black.opacity(0.5), radius: 3, y: 2)
                }

                Button { onPlay(progress.level) } label: {
                    StrokeText(text: "المستوى \(ar(progress.level + 1))", size: 38, stroke: Color(hex: 0x1D6B1F))
                }
                .buttonStyle(GameButtonStyle(height: 80, radius: 26))
                .padding(.horizontal, 60)
                .scaleEffect(bob ? 1.04 : 1)

                HStack(spacing: 14) {
                    HomeTile(emoji: "🎁", title: "هدية اليوم", badge: progress.giftReady) {
                        if progress.giftReady {
                            let n = progress.claimGift()
                            Sound.shared.play(.unlock); Haptics.success()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { gift = n }
                        } else { Haptics.fail() }
                    }
                    HomeTile(emoji: "🔥", title: progress.streak > 0 ? "سلسلة \(ar(progress.streak)) يوم" : "ابدأ سلسلة", badge: false) {}
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 10)
            }
            .padding(.top, 8)

            if let g = gift { GiftPopup(amount: g) { withAnimation { gift = nil } } }
        }
        .sheet(isPresented: $settings) { SettingsSheet().presentationDetents([.medium]) }
        .onAppear { withAnimation(.easeInOut(duration: 1.6).repeatForever()) { bob = true } }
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
                StrokeText(text: "هدية اليوم!", size: 46, fill: Theme.gold, width: 4)
                HStack(spacing: 8) {
                    StrokeText(text: "+\(ar(amount))", size: 44)
                    CoinIcon().frame(width: 44, height: 44)
                }
                .environment(\.layoutDirection, .leftToRight)
                Text("ارجع بكرة لهدية أكبر 🔥").font(Theme.body(18, .heavy)).foregroundStyle(.white)
                Button(action: done) { StrokeText(text: "يا سلام!", size: 28) }.buttonStyle(GameButtonStyle()).frame(width: 220)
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
            StrokeText(text: "الإعدادات", size: 40).padding(.top, 20)
            Toggle("الأصوات", isOn: Binding(get: { !soundOff }, set: { soundOff = !$0 }))
            Toggle("الموسيقى", isOn: Binding(get: { !musicOff }, set: { musicOff = !$0; if $0 { Sound.shared.startMusic() } else { Sound.shared.stopMusic() } }))
            Toggle("الاهتزاز", isOn: Binding(get: { !hapticsOff }, set: { hapticsOff = !$0 }))
            if isTestBuild {
                Button { confirmRestart = true } label: {
                    Label("ابدأ من المستوى ١ (تست فلايت)", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Theme.teal.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
                }
                .confirmationDialog("يرجع كل شي من الصفر: المستويات والعملات والمساعدات", isPresented: $confirmRestart, titleVisibility: .visible) {
                    Button("ابدأ من جديد", role: .destructive) { Progress.shared.reset(); dismiss() }
                    Button("إلغاء", role: .cancel) {}
                }
            }
            Spacer()
            Text("لملم · نسخة تجريبية").font(Theme.body(13)).foregroundStyle(.secondary)
        }
        .font(Theme.body(20, .heavy))
        .tint(Theme.teal)
        .padding(.horizontal, 28)
        .background(Theme.sand.ignoresSafeArea())
    }
}
