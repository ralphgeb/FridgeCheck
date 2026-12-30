import SwiftUI

struct HomeView: View {
    @ObservedObject var progress = Progress.shared
    var onPlay: (Int) -> Void
    @State private var gift: Int?
    @State private var settings = false
    @State private var bob = false

    var body: some View {
        let room = Rooms.room(forLevel: progress.level)
        let inRoom = progress.level % Rooms.levelsPerRoom
        ZStack {
            LinearGradient(colors: [Color(hex: 0x1BB5AE), Theme.tealDark], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            StarPattern(color: .white.opacity(0.07), spacing: 64).ignoresSafeArea()
            FloatingThings().ignoresSafeArea().allowsHitTesting(false)

            VStack(spacing: 14) {
                HStack {
                    Button { settings = true } label: {
                        Image(systemName: "gearshape.fill").font(.system(size: 22, weight: .black)).foregroundStyle(.white)
                            .frame(width: 46, height: 46).background(Circle().fill(Theme.teal)).overlay(Circle().strokeBorder(Theme.night, lineWidth: 3))
                    }.buttonStyle(.plain)
                    Spacer()
                    CoinPill(coins: progress.coins)
                }
                .padding(.horizontal, 18)

                VStack(spacing: -18) {
                    StrokeText(text: "لملم", size: 110, fill: Theme.gold, width: 5)
                        .rotationEffect(.degrees(bob ? -2 : 2))
                    StrokeText(text: "رتّب الفوضى!", size: 26, width: 2.5)
                }
                .padding(.top, 4)

                // the room you're on
                Panel(fill: .white, edge: Color(hex: 0xD7E6E4)) {
                    VStack(spacing: 10) {
                        RoomBackdrop(style: room.style)
                            .frame(height: 170)
                            .overlay(RoomPreviewPile(room: room))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.night, lineWidth: 3))
                        HStack {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(room.name).font(Theme.display(26)).foregroundStyle(Theme.ink)
                                Text(room.subtitle).font(Theme.body(15, .bold)).foregroundStyle(Theme.ink.opacity(0.6))
                            }
                            Spacer()
                            HStack(spacing: 5) {
                                ForEach(0..<Rooms.levelsPerRoom, id: \.self) { k in
                                    let idx = progress.level - inRoom + k
                                    Circle().fill(k < inRoom ? Theme.gold : k == inRoom ? Theme.teal : Color.gray.opacity(0.25))
                                        .frame(width: k == Rooms.levelsPerRoom - 1 ? 18 : 13, height: k == Rooms.levelsPerRoom - 1 ? 18 : 13)
                                        .overlay(Circle().strokeBorder(Theme.night, lineWidth: 2))
                                        .overlay { if Level.isHard(idx) { Text("🔥").font(.system(size: 9)) } }
                                }
                            }
                        }
                    }
                    .padding(12)
                }
                .padding(.horizontal, 22)

                Button { onPlay(progress.level) } label: {
                    VStack(spacing: -8) {
                        StrokeText(text: "العب", size: 40)
                        Text("المستوى \(ar(progress.level + 1))").font(Theme.body(17, .heavy)).foregroundStyle(.white)
                    }
                }
                .buttonStyle(GameButtonStyle(height: 84, radius: 28))
                .padding(.horizontal, 40)
                .scaleEffect(bob ? 1.03 : 1)

                Spacer(minLength: 0)

                HStack(spacing: 14) {
                    HomeTile(emoji: "🎁", title: "هدية اليوم", badge: progress.giftReady) {
                        if progress.giftReady {
                            let n = progress.claimGift()
                            Sound.shared.play(.unlock); Haptics.success()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { gift = n }
                        } else { Haptics.fail() }
                    }
                    HomeTile(emoji: "🔥", title: progress.streak > 0 ? "سلسلة \(ar(progress.streak)) يوم" : "ابدأ سلسلة", badge: false) {}
                    HomeTile(emoji: "🏠", title: "الغرف \(ar(min(progress.level / Rooms.levelsPerRoom + 1, Rooms.all.count)))/\(ar(Rooms.all.count))", badge: false) {}
                }
                .padding(.horizontal, 18)
                RoomsStrip(current: progress.level / Rooms.levelsPerRoom).padding(.bottom, 6)
            }
            .padding(.top, 8)

            if let g = gift { GiftPopup(amount: g) { withAnimation { gift = nil } } }
        }
        .sheet(isPresented: $settings) { SettingsSheet().presentationDetents([.medium]) }
        .onAppear { withAnimation(.easeInOut(duration: 1.6).repeatForever()) { bob = true } }
    }
}

/// A few items from the room scattered over its preview, so you can see what kind of mess is waiting.
struct RoomPreviewPile: View {
    let room: Room
    var body: some View {
        GeometryReader { g in
            ForEach(Array(room.items.prefix(9).enumerated()), id: \.offset) { i, id in
                StickerView(id: id).frame(width: 64, height: 64)
                    .rotationEffect(.degrees(Double((i * 37) % 50) - 25))
                    .position(x: g.size.width * (0.12 + CGFloat((i * 41) % 80) / 100), y: g.size.height * (0.5 + CGFloat((i * 29) % 42) / 100))
            }
        }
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

struct RoomsStrip: View {
    let current: Int
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Rooms.all) { r in
                    let open = r.id <= current
                    VStack(spacing: 2) {
                        RoomBackdrop(style: r.style).frame(width: 74, height: 56)
                            .overlay { if !open { Color.black.opacity(0.45); Image(systemName: "lock.fill").foregroundStyle(.white).font(.system(size: 20, weight: .black)) } }
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(r.id == current ? Theme.gold : Theme.night, lineWidth: r.id == current ? 4 : 2.5))
                        Text(r.name).font(Theme.body(11, .heavy)).foregroundStyle(.white).lineLimit(1)
                    }
                    .frame(width: 80)
                }
            }
            .padding(.horizontal, 18)
        }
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

/// Things drifting slowly behind the home screen.
struct FloatingThings: View {
    private let ids = ["ball", "dallah", "teddy", "fanous", "pad", "dates", "crown", "racecar", "eidiya", "lipstick", "camel", "icecream"]
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            GeometryReader { g in
                ForEach(Array(ids.enumerated()), id: \.offset) { i, id in
                    let speed = 14 + Double(i % 4) * 5
                    let y = (Double(i) * 97 + t * speed).truncatingRemainder(dividingBy: g.size.height + 120) - 60
                    StickerView(id: id).frame(width: 52, height: 52)
                        .rotationEffect(.degrees(sin(t * 0.6 + Double(i)) * 18))
                        .opacity(0.35)
                        .position(x: g.size.width * CGFloat((i * 37 + 11) % 100) / 100, y: g.size.height - y)
                }
            }
        }
    }
}

struct SettingsSheet: View {
    @AppStorage("soundOff") private var soundOff = false
    @AppStorage("musicOff") private var musicOff = false
    @AppStorage("hapticsOff") private var hapticsOff = false
    var body: some View {
        VStack(spacing: 16) {
            StrokeText(text: "الإعدادات", size: 40).padding(.top, 20)
            Toggle("الأصوات", isOn: Binding(get: { !soundOff }, set: { soundOff = !$0 }))
            Toggle("الموسيقى", isOn: Binding(get: { !musicOff }, set: { musicOff = !$0; if $0 { Sound.shared.startMusic() } else { Sound.shared.stopMusic() } }))
            Toggle("الاهتزاز", isOn: Binding(get: { !hapticsOff }, set: { hapticsOff = !$0 }))
            Spacer()
            Text("لملم · نسخة تجريبية").font(Theme.body(13)).foregroundStyle(.secondary)
        }
        .font(Theme.body(20, .heavy))
        .tint(Theme.teal)
        .padding(.horizontal, 28)
        .background(Theme.sand.ignoresSafeArea())
    }
}
