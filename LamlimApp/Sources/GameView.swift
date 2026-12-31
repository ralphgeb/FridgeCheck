import SwiftUI

struct GameScreen: View {
    @StateObject var model: GameModel
    @ObservedObject var progress = Progress.shared
    var onHome: () -> Void
    var onNext: () -> Void
    var onRetry: () -> Void

    var body: some View {
        ZStack {
            RoomLayer(model: model).ignoresSafeArea()
            VStack(spacing: 6) {
                TopBar(model: model, coins: progress.coins, onPause: { withAnimation(.spring) { model.state = .paused } })
                    .padding(.horizontal, 10)
                if model.blocked != nil {
                    BlockedBanner().transition(.move(edge: .top).combined(with: .opacity))
                }
                Spacer()
                TrayView(model: model).padding(.horizontal, 8)
                BasketsRow(model: model).padding(.horizontal, 4).padding(.bottom, 2)
            }
            ChecksLayer(model: model).allowsHitTesting(false)
            if model.tutorial && model.state == .playing { TutorialLayer(model: model).allowsHitTesting(false) }
            FlightsLayer(model: model).allowsHitTesting(false)
            PopsLayer(model: model).allowsHitTesting(false)
            overlay
        }
        .coordinateSpace(.named("game"))
    }

    @ViewBuilder private var overlay: some View {
        switch model.state {
        case .won: WinPanel(model: model, onNext: onNext, onHome: onHome).transition(.opacity)
        case .lost: LosePanel(model: model, onRetry: onRetry, onHome: onHome).transition(.opacity)
        case .paused: PausePanel(model: model, onHome: onHome).transition(.opacity)
        case .rescue: RescuePanel(model: model).transition(.opacity)
        case .playing: EmptyView()
        }
    }
}

// MARK: - The room: a picture you can slide sideways, with everything lying around on it

struct RoomLayer: View {
    @ObservedObject var model: GameModel
    @State private var zoom: CGFloat = 1          // pinch to look closer, up to 1.7 times
    @GestureState private var pinch: CGFloat = 1
    static let maxZoom: CGFloat = 1.7
    var body: some View {
        GeometryReader { g in
            let info = model.roomInfo
            let z = min(Self.maxZoom, max(1, zoom * pinch))
            let k = g.size.height / info.h * z
            let img = ArtStore.shared.room(model.level.room.art).0
            ScrollViewReader { proxy in
            ScrollView([.horizontal, .vertical], showsIndicators: false) {
                GeometryReader { room in
                ZStack(alignment: .topLeading) {
                    Image(uiImage: img).resizable().frame(width: info.w * k, height: info.h * k)
                    // markers for the look-around at the start of a new room
                    HStack(spacing: 0) {
                        Color.clear.frame(width: 1, height: 1).id("L")
                        Spacer(minLength: 0)
                        Color.clear.frame(width: 1, height: 1).id("C")
                        Spacer(minLength: 0)
                        Color.clear.frame(width: 1, height: 1).id("R")
                    }
                    .frame(width: info.w * k, height: 1)
                    ForEach(model.board.items) { it in
                        if model.board.present[it.id] {
                            let f = model.frame(it.id)
                            PlacedItem(art: it.art, flip: it.flip, tilt: it.tilt, hinted: model.hint == it.id, shake: model.blocked?.item == it.id ? model.blocked?.id : nil)
                                .frame(width: f.width * k, height: f.height * k)
                                .position(x: f.midX * k, y: f.midY * k)
                                .zIndex(Double(it.order))
                                .transition(.identity)
                        }
                    }
                    if let b = model.blocked, model.board.present[b.item] {
                        let f = model.frame(b.item)
                        SadFace().position(x: f.midX * k, y: f.midY * k).zIndex(10_000).transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: info.w * k, height: info.h * k)
                .contentShape(Rectangle())
                // the tap is read on the room picture itself, so it always picks what is under the finger, wherever the room has slid to;
                // where the room is on screen right now is read at the same moment, so the thing flies from where it lies
                .gesture(SpatialTapGesture(coordinateSpace: .local).onEnded { v in
                    model.pileOrigin = room.frame(in: .named("game")).origin
                    model.pileScale = k
                    model.tap(picture: CGPoint(x: v.location.x / k, y: v.location.y / k))
                })
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("game")) } action: { f in
                    model.pileOrigin = f.origin
                    model.pileScale = k
                }
                }
                .frame(width: info.w * k, height: info.h * k)
            }
            .defaultScrollAnchor(.center)
            .scrollBounceBehavior(.basedOnSize)
            .simultaneousGesture(
                MagnifyGesture()
                    .updating($pinch) { v, st, _ in st = v.magnification }
                    .onEnded { v in withAnimation(.spring(response: 0.3)) { zoom = min(Self.maxZoom, max(1, zoom * v.magnification)) } }
            )
            .onAppear { if let zz = Demo.value("-zoom") { zoom = CGFloat(zz) / 10 } }
            .onAppear {
                // the first level in a room slides across it once, so you know there's more to either side
                guard model.level.index % Rooms.levelsPerRoom == 0 else { return }
                let steps: [(Double, String, Double)] = [(0.5, "L", 0.7), (1.35, "R", 1.1), (2.6, "C", 0.7)]
                for (at, id, d) in steps {
                    DispatchQueue.main.asyncAfter(deadline: .now() + at) {
                        withAnimation(.easeInOut(duration: d)) { proxy.scrollTo(id, anchor: id == "L" ? .leading : id == "R" ? .trailing : .center) }
                    }
                }
            }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

struct PlacedItem: View {
    let art: String
    let flip: Bool
    var tilt: Double = 0
    let hinted: Bool
    let shake: UUID?
    @State private var glow = false
    @State private var wobble: CGFloat = 0
    private var turnPoint: UnitPoint {
        let a = ArtStore.shared.item(art)
        let x = a.anchor.x / max(1, a.size.width)
        return UnitPoint(x: flip ? 1 - x : x, y: a.anchor.y / max(1, a.size.height))
    }
    var body: some View {
        Image(uiImage: ArtStore.shared.item(art).image)
            .resizable()
            .scaleEffect(x: flip ? -1 : 1, y: 1)
            .rotationEffect(.degrees(tilt), anchor: turnPoint)
            .offset(x: wobble)
            .onChange(of: shake) { _, s in
                guard s != nil else { return }
                withAnimation(.linear(duration: 0.05).repeatCount(5, autoreverses: true)) { wobble = 4 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { wobble = 0 }
            }
            .shadow(color: hinted ? Color(hex: 0xFFE14D) : .clear, radius: hinted ? (glow ? 3 : 1.5) : 0)
            .shadow(color: hinted ? Color(hex: 0xFFE14D) : .clear, radius: hinted ? (glow ? 3 : 1.5) : 0)
            .shadow(color: hinted ? Color(hex: 0xFFE14D) : .clear, radius: hinted ? 1 : 0)
            .scaleEffect(hinted && glow ? 1.06 : 1, anchor: .bottom)
            .animation(hinted ? .easeInOut(duration: 0.45).repeatForever() : .default, value: glow)
            .onChange(of: hinted, initial: true) { _, h in glow = h }
            .allowsHitTesting(false)
    }
}

// MARK: - Top bar

struct TopBar: View {
    @ObservedObject var model: GameModel
    @ObservedObject var progress = Progress.shared
    let coins: Int
    var onPause: () -> Void
    var body: some View {
        HStack(spacing: 5) {
            Button(action: onPause) {
                Image(systemName: "gearshape.fill").font(.system(size: 19, weight: .black)).foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x3AA0FF), Color(hex: 0x1C63D6)], startPoint: .top, endPoint: .bottom)))
                    .overlay(Circle().strokeBorder(Color(hex: 0x0E3A8A), lineWidth: 2.5))
            }
            .buttonStyle(.plain)
            VStack(spacing: 2) {
                Text("المستوى \(ar(model.level.index + 1))")
                    .font(Theme.body(15, .heavy)).foregroundStyle(.white)
                    .lineLimit(1).fixedSize()
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(Capsule().fill(Color.black.opacity(0.42)))
                if model.level.hard {
                    Text("صعب 🔥").font(Theme.body(12, .heavy)).foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 1)
                        .background(Capsule().fill(Theme.red)).overlay(Capsule().strokeBorder(Theme.night, lineWidth: 1.5))
                }
            }
            Spacer(minLength: 0)
            SmallBooster(icon: "arrow.uturn.backward", count: progress.undo, color: Theme.plum) { spend(\.undo) { model.useUndo() } }
            SmallBooster(icon: "sparkles", count: progress.magnet, color: Theme.red) { spend(\.magnet) { model.useMagnet() } }
            SmallBooster(icon: "plus", count: progress.slot, color: Theme.goldDeep, disabled: model.extraSlotUsed) { spend(\.slot) { model.useExtraSlot() } }
            Button { withAnimation(.spring(response: 0.3)) { Shop.shared.open = true } } label: { CoinPill(coins: coins, plus: true) }
                .buttonStyle(.plain)
        }
    }

    /// Uses a booster if you have one; otherwise buys one for 100 coins.
    private func spend(_ key: ReferenceWritableKeyPath<Progress, Int>, _ use: () -> Bool) {
        if progress[keyPath: key] > 0 {
            if use() { progress[keyPath: key] -= 1 }
        } else if progress.coins >= 100 {
            if use() { withAnimation { progress.coins -= 100 }; Sound.shared.play(.coin) }
        } else {
            Haptics.fail()
        }
    }
}

/// A round booster button for the top bar, with how many you have.
struct SmallBooster: View {
    let icon: String, count: Int, color: Color
    var disabled = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: icon).font(.system(size: 17, weight: .black)).foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(color))
                    .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 2).padding(2.5))
                    .overlay(Circle().strokeBorder(Theme.night, lineWidth: 2.5))
                Group {
                    if count > 0 { Text(ar(count)).font(Theme.body(12, .heavy)) } else { Text("+").font(Theme.body(13, .heavy)) }
                }
                .foregroundStyle(.white)
                .frame(minWidth: 18, minHeight: 18)
                .background(Circle().fill(count > 0 ? Theme.green : Theme.night))
                .overlay(Circle().strokeBorder(Theme.night, lineWidth: 1.5))
                .offset(x: 4, y: 4)
            }
            .opacity(disabled ? 0.4 : 1)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

/// "Something is on top of it", under the top bar.
struct BlockedBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "xmark").font(.system(size: 13, weight: .black)).foregroundStyle(.white)
                .frame(width: 24, height: 24).background(Circle().fill(Theme.red))
            Text("فيه شي فوقه! شيل اللي فوق أول").font(Theme.body(16, .heavy)).foregroundStyle(Theme.night)
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(Capsule().fill(Color(hex: 0xFFF7EC)))
        .overlay(Capsule().strokeBorder(Theme.night, lineWidth: 2.5))
        .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
    }
}

/// A sad little face over the thing you can't reach yet.
struct SadFace: View {
    @State private var pop = false
    var body: some View {
        Text("😣").font(.system(size: 30))
            .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            .scaleEffect(pop ? 1 : 0.4)
            .onAppear { withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { pop = true } }
    }
}

// MARK: - Boxes

struct BasketsRow: View {
    @ObservedObject var model: GameModel
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { s in
                BoxView(slot: s, basket: model.board.slots[s], bump: model.basketBump[s], sample: sample(s),
                        locked: s == 2 && model.board.thirdLocked, unlock: { model.unlockBasket() })
                    .id(model.basketGen[s])
                    .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .scale(scale: 0.3).combined(with: .opacity)))
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("game")) } action: { model.basketFrames[s] = $0 }
            }
        }
        .frame(height: 112)
    }
    /// One of the drawings in this category, shown peeking out of the basket.
    private func sample(_ s: Int) -> String? {
        guard let k = model.board.slots[s]?.spec.kind else { return nil }
        return model.board.items.first { $0.kind == k }?.art
    }
}

/// A woven basket with a Sadu cloth over its rim, a tag saying what goes in it, and how many so far.
struct BoxView: View {
    let slot: Int
    let basket: Basket?
    let bump: Int
    let sample: String?
    var locked = false
    var unlock: () -> Void = {}
    @State private var pulse = false

    var body: some View {
        ZStack {
            if locked {
                Button(action: unlock) {
                    GeometryReader { g in
                        let w = g.size.width, h = w * 104 / 120
                        ZStack(alignment: .top) {
                            Image(uiImage: UIImage(named: "basket\(slot % 3)_back.png") ?? UIImage()).resizable().frame(width: w, height: h)
                            Image(uiImage: UIImage(named: "basket\(slot % 3)_front.png") ?? UIImage()).resizable().frame(width: w, height: h)
                        }
                        .saturation(0.15).opacity(0.75)
                        .overlay(alignment: .center) {
                            VStack(spacing: 3) {
                                Image(systemName: "lock.fill").font(.system(size: 22, weight: .black)).foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.4), radius: 2)
                                HStack(spacing: 5) {
                                    AdBadge(size: 22)
                                    Text("افتح").font(Theme.body(15, .heavy)).foregroundStyle(Color(hex: 0x4A2A14))
                                }
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Capsule().fill(Color(hex: 0xFFF7E6)))
                                .overlay(Capsule().strokeBorder(Color(hex: 0x4A2A14), lineWidth: 1.8))
                            }
                            .offset(y: h * 0.12)
                        }
                        .frame(width: w, height: g.size.height, alignment: .bottom)
                    }
                }
                .buttonStyle(.plain)
            } else if let b = basket {
                GeometryReader { g in
                    let w = g.size.width, h = w * 104 / 120
                    ZStack(alignment: .top) {
                        Image(uiImage: UIImage(named: "basket\(slot % 3)_back.png") ?? UIImage()).resizable().frame(width: w, height: h)
                        if let sample {
                            Image(uiImage: ArtStore.shared.item(sample).image).resizable().scaledToFit()
                                .frame(width: w * 0.36, height: w * 0.36)
                                .rotationEffect(.degrees(-8))
                                .offset(x: -w * 0.14, y: h * 0.02)
                        }
                        Image(uiImage: UIImage(named: "basket\(slot % 3)_front.png") ?? UIImage()).resizable().frame(width: w, height: h)
                        // the tag
                        VStack(spacing: 1) {
                            Text(Names.of(b.spec.kind)).font(Theme.body(15, .heavy)).foregroundStyle(Color(hex: 0x4A2A14))
                                .lineLimit(1).minimumScaleFactor(0.6)
                            Text("\(ar(b.have))/\(ar(b.spec.need))")
                                .font(Theme.body(14, .heavy)).foregroundStyle(.white)
                                .padding(.horizontal, 9)
                                .background(Capsule().fill(Color(hex: 0x4A2A14).opacity(0.85)))
                        }
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(hex: 0xFFF7E6)))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color(hex: 0x4A2A14), lineWidth: 1.8))
                        .frame(maxWidth: w * 0.8)
                        .offset(y: h * 0.47)
                    }
                    .frame(width: w, height: g.size.height, alignment: .bottom)
                }
                .overlay {
                    if b.closing {
                        Image(systemName: "checkmark").font(.system(size: 26, weight: .black)).foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(Theme.green)).overlay(Circle().strokeBorder(.white, lineWidth: 3))
                            .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
                            .transition(.scale(scale: 0.2).combined(with: .opacity))
                    }
                }
            } else {
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white.opacity(0.18))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [6, 6])))
                    .padding(.top, 20).padding(.horizontal, 8)
            }
        }
        .frame(maxWidth: .infinity)
        .scaleEffect(pulse ? 1.07 : 1, anchor: .bottom)
        .animation(.spring(response: 0.25, dampingFraction: 0.45), value: pulse)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: basket?.closing)
        .onChange(of: bump) { _, _ in
            pulse = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { pulse = false }
        }
    }
}

// MARK: - The tray

struct TrayView: View {
    @ObservedObject var model: GameModel
    @State private var shake: CGFloat = 0

    var body: some View {
        let cap = model.board.trayCap
        HStack(spacing: 5) {
            ForEach(0..<max(cap, Level.trayMax), id: \.self) { i in
                ZStack {
                    if i >= cap {
                        // locked: watch an ad to open it
                        Button { model.unlockTraySpace() } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color(hex: 0xD9D2CC))
                                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color(hex: 0xB5ABA3), lineWidth: 1.5))
                                Image(systemName: "lock.fill").font(.system(size: 15, weight: .black)).foregroundStyle(Color(hex: 0x8C817A))
                                    .offset(y: -5)
                                AdBadge(size: 17).offset(y: 12)
                            }
                        }
                        .buttonStyle(.plain)
                    } else {
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color(hex: 0xF4DAD6))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color(hex: 0xD9B3AE), lineWidth: 1.5))
                    }
                    if i < model.board.tray.count {
                        Image(uiImage: ArtStore.shared.item(model.board.items[model.board.tray[i]].art).image)
                            .resizable().scaledToFit().padding(4)
                            .transition(.scale(scale: 0.3).combined(with: .opacity))
                    }
                }
                .aspectRatio(1, contentMode: .fit)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("game")) } action: { f in
                    if model.trayFrames.count <= i { model.trayFrames += Array(repeating: .zero, count: i + 1 - model.trayFrames.count) }
                    model.trayFrames[i] = f
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .padding(7)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: 0xFFF7EC)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color(hex: 0x1F66D1), lineWidth: 3.5))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color(hex: 0x123F94), lineWidth: 1).padding(-2))
        .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
        .frame(height: 58)
        .overlay {
            if model.board.tray.count >= cap - 1 && model.state == .playing {
                RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.red, lineWidth: 4)
                    .shadow(color: Theme.red, radius: 6).allowsHitTesting(false)
            }
        }
        .offset(x: shake)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: model.board.tray)
        .onChange(of: model.shakeTray) { _, _ in
            withAnimation(.linear(duration: 0.05).repeatCount(5, autoreverses: true)) { shake = 9 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { shake = 0 }
        }
    }
}

// MARK: - Level 1: a pointing hand and one line of help

struct TutorialLayer: View {
    @ObservedObject var model: GameModel
    @State private var press = false
    var body: some View {
        ZStack {
            if let h = model.hint, model.board.present[h] {
                let p = model.screenCenter(h)
                Text("👆").font(.system(size: 50))
                    .scaleEffect(press ? 0.86 : 1)
                    .position(x: p.x + 16, y: p.y + 38 + (press ? -6 : 0))
                    .onAppear { withAnimation(.easeInOut(duration: 0.5).repeatForever()) { press = true } }
            }
            VStack {
                Spacer()
                Text(model.board.tray.isEmpty ? "اضغط على الأغراض اللي تطلبها الصناديق" : "انتبه! لو امتلت الخانات تخسر")
                    .font(Theme.body(18, .heavy)).foregroundStyle(.white).multilineTextAlignment(.center)
                    .padding(.horizontal, 20).padding(.vertical, 10)
                    .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0x3AA0FF), Color(hex: 0x1C63D6)], startPoint: .top, endPoint: .bottom)))
                    .overlay(Capsule().strokeBorder(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.25), radius: 4, y: 3)
                    .padding(.bottom, 200)
            }
        }
    }
}

// MARK: - Flying things, sparkles, ticks and floating words

struct FlightsLayer: View {
    @ObservedObject var model: GameModel
    var body: some View {
        ZStack {
            ForEach(model.flights) { f in
                FlightView(f: f, duration: model.flightTime)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct FlightView: View {
    let f: Flight
    let duration: Double
    @State private var go = false
    private let sparkle: [Color] = [Color(hex: 0xFFE14D), Color(hex: 0x6FE3FF), Color(hex: 0xFF7EB6), Color(hex: 0x8CF57A), .white]
    var body: some View {
        ZStack {
            // a trail of coloured sparkles following the item
            ForEach(0..<7, id: \.self) { k in
                Circle().fill(sparkle[k % sparkle.count])
                    .frame(width: 7 - CGFloat(k) * 0.6, height: 7 - CGFloat(k) * 0.6)
                    .opacity(go ? 0 : 0.95)
                    .modifier(ArcMove(t: go ? 1 : 0, from: f.from, to: f.to, fromSize: 7, toSize: 4, rotation: 0))
                    .animation(.easeIn(duration: duration).delay(Double(k + 1) * 0.035), value: go)
            }
            Image(uiImage: ArtStore.shared.item(f.kind).image).resizable().scaledToFit()
                .modifier(ArcMove(t: go ? 1 : 0, from: f.from, to: f.to, fromSize: f.fromSize, toSize: f.toSize, rotation: f.fromRotation))
                .animation(.easeIn(duration: duration), value: go)
        }
        .onAppear { go = true }
    }
}

/// Moves along a little arc: a hop up first, a slight squash and stretch, shrinking to fit where it lands.
struct ArcMove: ViewModifier, Animatable {
    var t: CGFloat
    let from: CGPoint, to: CGPoint
    let fromSize: CGFloat, toSize: CGFloat
    let rotation: Double
    var animatableData: CGFloat { get { t } set { t = newValue } }

    func body(content: Content) -> some View {
        let lift = -min(90, abs(to.y - from.y) * 0.25 + 30) * sin(.pi * t)
        let x = from.x + (to.x - from.x) * t
        let y = from.y + (to.y - from.y) * t + lift
        let pop = 1 + 0.22 * sin(.pi * min(1, t * 2.4))
        let s = (fromSize + (toSize - fromSize) * t) * (t < 0.42 ? pop : 1)
        let stretch = 1 + 0.12 * sin(.pi * t)
        return content
            .frame(width: s, height: s)
            .scaleEffect(x: 1 / stretch, y: stretch)
            .rotationEffect(.degrees(rotation * (1 - t) + 12 * sin(.pi * t)))
            .position(x: x, y: y)
    }
}

struct ChecksLayer: View {
    @ObservedObject var model: GameModel
    var body: some View {
        ZStack {
            ForEach(model.checks) { c in TickMark().position(c.at) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct TickMark: View {
    @State private var shown = false
    var body: some View {
        Image(systemName: "checkmark").font(.system(size: 22, weight: .black)).foregroundStyle(Color(hex: 0x3BD16F))
            .shadow(color: Color(hex: 0x0E5A2A), radius: 0, x: 1.2, y: 1.2)
            .shadow(color: .white, radius: 2)
            .scaleEffect(shown ? 1 : 0.2)
            .opacity(shown ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) { shown = true }
                withAnimation(.easeIn(duration: 0.2).delay(0.45)) { shown = false }
            }
    }
}

struct PopsLayer: View {
    @ObservedObject var model: GameModel
    var body: some View {
        ZStack {
            ForEach(model.pops) { p in
                FloatingWord(pop: p).position(p.at)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct FloatingWord: View {
    let pop: Pop
    @State private var up = false
    var body: some View {
        StrokeText(text: pop.text, size: pop.big ? 40 : 26, fill: pop.big ? Theme.gold : .white, width: pop.big ? 3.5 : 2.5)
            .scaleEffect(up ? 1 : 0.3)
            .offset(y: up ? -34 : 0)
            .opacity(up ? 1 : 0)
            .onAppear { withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { up = true } }
    }
}

// MARK: - Boosters

struct BoosterBar: View {
    @ObservedObject var model: GameModel
    @ObservedObject var progress = Progress.shared
    var body: some View {
        HStack(spacing: 18) {
            BoosterButton(icon: "arrow.uturn.backward", label: "رجوع", count: progress.undo, color: Theme.plum) {
                spend(\.undo) { model.useUndo() }
            }
            BoosterButton(icon: "sparkles", label: "مغناطيس", count: progress.magnet, color: Theme.red) {
                spend(\.magnet) { model.useMagnet() }
            }
            BoosterButton(icon: "plus.circle.fill", label: "خانة", count: progress.slot, color: Theme.goldDeep, disabled: model.extraSlotUsed) {
                spend(\.slot) { model.useExtraSlot() }
            }
        }
        .frame(height: 78)
    }

    /// Uses a booster if you have one; otherwise buys one for 100 coins.
    private func spend(_ key: ReferenceWritableKeyPath<Progress, Int>, _ use: () -> Bool) {
        if progress[keyPath: key] > 0 {
            if use() { progress[keyPath: key] -= 1 }
        } else if progress.coins >= 100 {
            if use() { withAnimation { progress.coins -= 100 }; Sound.shared.play(.coin) }
        } else {
            Haptics.fail()
        }
    }
}

struct BoosterButton: View {
    let icon: String, label: String, count: Int, color: Color
    var disabled = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon).font(.system(size: 24, weight: .black)).foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .background(Circle().fill(color))
                        .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 3).padding(3))
                        .overlay(Circle().strokeBorder(Theme.night, lineWidth: 3))
                    Group {
                        if count > 0 { Text(ar(count)).font(Theme.body(15, .heavy)).foregroundStyle(.white) }
                        else { HStack(spacing: 1) { Text("١٠٠").font(Theme.body(11, .heavy)); CoinIcon().frame(width: 12, height: 12) }.foregroundStyle(.white) }
                    }
                    .padding(.horizontal, 7).frame(minWidth: 24, minHeight: 24)
                    .background(Capsule().fill(count > 0 ? Theme.green : Theme.night))
                    .overlay(Capsule().strokeBorder(Theme.night, lineWidth: 2))
                    .offset(x: 8, y: -4)
                }
                Text(label).font(Theme.body(13, .heavy)).foregroundStyle(.white)
            }
            .opacity(disabled ? 0.4 : 1)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

// MARK: - End of level

struct WinPanel: View {
    @ObservedObject var model: GameModel
    var onNext: () -> Void
    var onHome: () -> Void
    @State private var shown = 0
    @State private var burst = false
    @State private var card = false          // first the clean room and a big "all clean!", then the reward card
    @State private var banner = false

    var body: some View {
        ZStack {
            if card { Color.black.opacity(0.55).ignoresSafeArea().transition(.opacity) }
            Confetti(go: burst).ignoresSafeArea().allowsHitTesting(false)
            if !card {
                Sparkles().ignoresSafeArea().allowsHitTesting(false)
                StrokeText(text: "كلّه نظيف!", size: 66, fill: Theme.gold, stroke: Color(hex: 0x8A3A10), width: 5)
                    .rotationEffect(.degrees(-4))
                    .scaleEffect(banner ? 1 : 0.2)
                    .opacity(banner ? 1 : 0)
                    .offset(y: -120)
                    .transition(.scale.combined(with: .opacity))
            }
            if card {
            VStack(spacing: 14) {
                StrokeText(text: model.starsEarned == 3 ? "ممتاز!" : "رتّبتها!", size: 60, fill: Theme.gold, width: 4)
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { i in
                        ZStack {
                            Image(systemName: "star.fill").font(.system(size: i == 1 ? 74 : 58, weight: .black)).foregroundStyle(Theme.night)
                            Image(systemName: "star.fill").font(.system(size: i == 1 ? 60 : 46, weight: .black))
                                .foregroundStyle(i < model.starsEarned && shown > i ? Theme.gold : Color(hex: 0x3B4A7A))
                        }
                            .scaleEffect(shown > i ? 1 : 0.2)
                            .offset(y: i == 1 ? -14 : 0)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                Panel {
                    VStack(spacing: 10) {
                        Text("المستوى \(ar(model.level.index + 1)) · \(model.level.room.name)").font(Theme.body(18, .heavy)).foregroundStyle(Theme.ink)
                        if model.level.index % Rooms.levelsPerRoom == Rooms.levelsPerRoom - 1 {
                            let next = Rooms.room(forLevel: model.level.index + 1)
                            HStack(spacing: 6) {
                                Image(systemName: "lock.open.fill").foregroundStyle(Theme.goldDeep)
                                Text("فتحت غرفة جديدة: \(next.name)").font(Theme.body(16, .heavy)).foregroundStyle(Theme.tealDeep)
                            }
                        }
                        HStack(spacing: 8) {
                            Text("+\(ar(model.reward))").font(Theme.display(36)).foregroundStyle(Theme.goldDeep)
                            CoinIcon().frame(width: 34, height: 34)
                        }
                        .environment(\.layoutDirection, .leftToRight)
                        Button(action: onNext) { StrokeText(text: "التالي", size: 30) }
                            .buttonStyle(GameButtonStyle())
                        Button(action: onHome) { Text("الرئيسية").font(Theme.body(18, .heavy)).foregroundStyle(Theme.tealDeep) }
                            .buttonStyle(.plain)
                    }
                    .padding(20)
                }
                .frame(width: 300)
            }
            }
        }
        .onAppear {
            burst = true
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { banner = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { withAnimation(.easeInOut(duration: 0.3)) { card = true } }
            for i in 0..<3 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.95 + Double(i) * 0.28) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { shown = i + 1 }
                    if i < model.starsEarned { Sound.shared.play(.coin); Haptics.tap() }
                }
            }
        }
    }
}

struct LosePanel: View {
    @ObservedObject var model: GameModel
    var onRetry: () -> Void
    var onHome: () -> Void
    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 14) {
                StrokeText(text: "ما خلصت!", size: 50, fill: .white, stroke: Theme.redDeep, width: 4)
                Panel {
                    VStack(spacing: 12) {
                        Text("الصينية امتلت. جرّب مرة ثانية؟").font(Theme.body(19, .heavy)).foregroundStyle(Theme.ink)
                        Button(action: onRetry) { StrokeText(text: "من جديد", size: 28) }
                            .buttonStyle(GameButtonStyle())
                        Button(action: onHome) { Text("الرئيسية").font(Theme.body(18, .heavy)).foregroundStyle(Theme.tealDeep) }
                            .buttonStyle(.plain)
                    }
                    .padding(20)
                }
                .frame(width: 310)
            }
        }
    }
}

/// The tray filled up: before losing, send a few things back to where they were lying and keep going
/// (one for watching an ad, three for coins). Hold anywhere to peek at the room.
struct RescuePanel: View {
    @ObservedObject var model: GameModel
    @ObservedObject var progress = Progress.shared
    @State private var peek = false
    @State private var appear = false
    @State private var bob = false

    var body: some View {
        let tray = model.board.tray
        ZStack {
            Color.black.opacity(peek ? 0 : 0.62).ignoresSafeArea()
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 0.15, maximumDistance: 60, pressing: { p in withAnimation(.easeOut(duration: 0.15)) { peek = p } }, perform: {})
            VStack(spacing: 12) {
                HStack {
                    Button { model.giveUp() } label: { RoundGlossy(icon: "xmark") }.buttonStyle(.plain)
                    Spacer()
                    Button { withAnimation(.spring(response: 0.3)) { Shop.shared.open = true } } label: { CoinPill(coins: progress.coins, plus: true) }
                        .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                Spacer(minLength: 0)
                // the card: the tray, an arrow, and the room the things go back to
                VStack(spacing: 0) {
                    Ribbon(text: "الصينية امتلت!").zIndex(1).padding(.bottom, -14)
                    Panel(fill: Color(hex: 0xFFF3DC), edge: Color(hex: 0xE2B77A)) {
                        VStack(spacing: 8) {
                            Text("رجّع أغراض لمكانها في الغرفة وكمّل اللعب").font(Theme.body(15, .heavy)).foregroundStyle(Theme.ink.opacity(0.8))
                                .padding(.top, 20)
                            HStack(spacing: 5) {
                                ForEach(Array(tray.enumerated()), id: \.1) { k, i in
                                    RescueSlot(art: model.board.items[i].art, picked: k >= tray.count - 3)
                                }
                            }
                            .environment(\.layoutDirection, .rightToLeft)
                            .padding(7)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LinearGradient(colors: [Color(hex: 0x3E8CF0), Color(hex: 0x1F5FC8)], startPoint: .top, endPoint: .bottom)))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.night, lineWidth: 2.5))
                            GoldArrow().frame(width: 40, height: 44).offset(y: bob ? 4 : -2)
                            RoomThumb(art: model.level.room.art)
                        }
                        .padding(.horizontal, 14).padding(.bottom, 16)
                    }
                    .background(StarPattern(color: Color(hex: 0xC98B3A).opacity(0.1), spacing: 40).clipShape(RoundedRectangle(cornerRadius: 26)))
                }
                .frame(width: 330)
                .scaleEffect(appear ? 1 : 0.6).opacity(appear ? 1 : 0)
                VStack(spacing: 10) {
                    Button { model.rescueWithAd() } label: {
                        RescueButtonLabel(title: "رجّع غرض واحد") {
                            Image(uiImage: UIImage(named: "adbadge.png") ?? UIImage()).resizable().scaledToFit().frame(width: 44)
                        }
                    }
                    .buttonStyle(GameButtonStyle(fill: Color(hex: 0x2F7BEA), edge: Color(hex: 0x1A4AA6), height: 70))
                    Button {
                        if !model.rescueWithCoins() { Haptics.fail(); withAnimation(.spring(response: 0.3)) { Shop.shared.open = true } }
                    } label: {
                        RescueButtonLabel(title: "رجّع ٣ أغراض") {
                            VStack(spacing: -4) {
                                Image(uiImage: UIImage(named: "coins0.png") ?? UIImage()).resizable().scaledToFit().frame(width: 46)
                                Text(ar(GameModel.rescueCoins)).font(Theme.body(16, .heavy)).foregroundStyle(.white)
                                    .shadow(color: Theme.night.opacity(0.6), radius: 0, y: 1.5)
                            }
                        }
                    }
                    .buttonStyle(GameButtonStyle(fill: Color(hex: 0x52C234), edge: Color(hex: 0x2E8A1C), height: 70))
                }
                .frame(width: 310)
                .padding(.top, 6)
                HStack(spacing: 6) {
                    Image(systemName: "hand.point.up.left.fill").foregroundStyle(.white)
                    Text("اضغط مطوّلاً لرؤية الغرفة").font(Theme.body(15, .heavy)).foregroundStyle(.white.opacity(0.92))
                }
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Capsule().fill(.black.opacity(0.3)))
                .allowsHitTesting(false)
                Spacer(minLength: 0)
                Spacer(minLength: 0)
            }
            .opacity(peek ? 0 : 1)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { appear = true }
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { bob = true }
        }
    }
}

/// A tray space on the rescue card; the ones that go back glow gold.
struct RescueSlot: View {
    let art: String
    let picked: Bool
    var body: some View {
        Image(uiImage: ArtStore.shared.item(art).image).resizable().scaledToFit()
            .padding(4).frame(width: 38, height: 38)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(LinearGradient(colors: picked ? [Color(hex: 0xFFF6C8), Color(hex: 0xFFD45A)] : [Color(hex: 0xFFF7EE), Color(hex: 0xEFD9D2)], startPoint: .top, endPoint: .bottom)))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(picked ? Color(hex: 0xB86A06) : Color(hex: 0x9C8077), lineWidth: picked ? 2.5 : 1.5))
            .shadow(color: picked ? Theme.gold.opacity(0.8) : .clear, radius: 4)
    }
}

/// A chunky golden arrow.
struct GoldArrow: View {
    var body: some View {
        ArrowShape()
            .fill(LinearGradient(colors: [Color(hex: 0xFFF08A), Color(hex: 0xFFC233), Color(hex: 0xE08A0E)], startPoint: .top, endPoint: .bottom))
            .overlay(ArrowShape().stroke(Color(hex: 0x6B3A04), style: StrokeStyle(lineWidth: 3, lineJoin: .round)))
            .background(ArrowShape().fill(Color(hex: 0x6B3A04)).offset(y: 3))
            .shadow(color: .black.opacity(0.25), radius: 2, y: 2)
    }
}

struct ArrowShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        p.move(to: CGPoint(x: w * 0.3, y: 0))
        p.addLine(to: CGPoint(x: w * 0.7, y: 0))
        p.addLine(to: CGPoint(x: w * 0.7, y: h * 0.5))
        p.addLine(to: CGPoint(x: w, y: h * 0.5))
        p.addLine(to: CGPoint(x: w * 0.5, y: h))
        p.addLine(to: CGPoint(x: 0, y: h * 0.5))
        p.addLine(to: CGPoint(x: w * 0.3, y: h * 0.5))
        p.closeSubpath()
        return p
    }
}

/// A little framed picture of the room, where the things go back to.
struct RoomThumb: View {
    let art: String
    var body: some View {
        Image(uiImage: ArtStore.shared.room(art).0).resizable().scaledToFill()
            .frame(width: 190, height: 92).clipped()
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(LinearGradient(colors: [Color(hex: 0xD99A55), Color(hex: 0x8A4B22)], startPoint: .top, endPoint: .bottom), lineWidth: 6))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.night, lineWidth: 2.5))
            .overlay(alignment: .bottom) {
                HStack(spacing: 5) {
                    Image(systemName: "house.fill").font(.system(size: 12, weight: .black))
                    Text("مكانها في الغرفة").font(Theme.body(13, .heavy))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 3)
                .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFA43A), Color(hex: 0xE06A10)], startPoint: .top, endPoint: .bottom)))
                .overlay(Capsule().strokeBorder(Theme.night, lineWidth: 2))
                .offset(y: 10)
            }
            .shadow(color: .black.opacity(0.25), radius: 3, y: 3)
            .padding(.bottom, 8)
    }
}

struct RescueButtonLabel<Badge: View>: View {
    let title: String
    @ViewBuilder let badge: () -> Badge
    var body: some View {
        HStack(spacing: 12) {
            badge()
            VStack(alignment: .leading, spacing: -4) {
                Text(title).font(Theme.body(16, .heavy)).foregroundStyle(.white)
                    .shadow(color: Theme.night.opacity(0.6), radius: 0, y: 1.5)
                StrokeText(text: "واصل", size: 28)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
    }
}

struct PausePanel: View {
    @ObservedObject var model: GameModel
    var onHome: () -> Void
    @AppStorage("soundOff") private var soundOff = false
    @AppStorage("musicOff") private var musicOff = false
    @AppStorage("hapticsOff") private var hapticsOff = false
    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea().onTapGesture { resume() }
            VStack(spacing: 14) {
                StrokeText(text: "استراحة", size: 50)
                Panel {
                    VStack(spacing: 12) {
                        HStack(spacing: 14) {
                            toggle("speaker.wave.2.fill", "speaker.slash.fill", $soundOff)
                            toggle("music.note", "music.note", $musicOff)
                            toggle("iphone.radiowaves.left.and.right", "iphone.slash", $hapticsOff)
                        }
                        Button(action: resume) { StrokeText(text: "كمّل اللعب", size: 28) }.buttonStyle(GameButtonStyle())
                        Button(action: onHome) { StrokeText(text: "الرئيسية", size: 24) }
                            .buttonStyle(GameButtonStyle(fill: Theme.teal, edge: Theme.tealDeep, height: 54))
                    }
                    .padding(20)
                }
                .frame(width: 300)
            }
        }
        .onChange(of: musicOff) { _, off in if off { Sound.shared.stopMusic() } else { Sound.shared.startMusic() } }
    }
    private func resume() { withAnimation(.spring) { model.state = .playing } }
    private func toggle(_ on: String, _ off: String, _ flag: Binding<Bool>) -> some View {
        Button { flag.wrappedValue.toggle(); Haptics.tap() } label: {
            Image(systemName: flag.wrappedValue ? off : on).font(.system(size: 24, weight: .black)).foregroundStyle(.white)
                .frame(width: 62, height: 62)
                .background(Circle().fill(flag.wrappedValue ? Color.gray : Theme.teal))
                .overlay(Circle().strokeBorder(Theme.night, lineWidth: 3))
        }
        .buttonStyle(.plain)
    }
}

/// Twinkling stars all over the clean room.
struct Sparkles: View {
    @State private var start = Date()
    private let bits: [(x: CGFloat, y: CGFloat, d: Double, s: CGFloat)] = (0..<40).map { _ in
        (CGFloat.random(in: 0...1), CGFloat.random(in: 0.2...0.95), Double.random(in: 0...1.2), CGFloat.random(in: 8...20))
    }
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSince(start)
            Canvas { ctx, size in
                for b in bits {
                    let k = sin(max(0, t - b.d) * 4)
                    guard k > 0 else { continue }
                    let r = b.s * k
                    let c = CGPoint(x: b.x * size.width, y: b.y * size.height)
                    var p = Path()
                    p.move(to: CGPoint(x: c.x, y: c.y - r)); p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: c)
                    p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: c); p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: c)
                    p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: c)
                    ctx.fill(p, with: .color(Color(hex: 0xFFF3B0).opacity(0.95)))
                }
            }
        }
        .onAppear { start = Date() }
    }
}

/// Paper confetti in the palette's colours.
struct Confetti: View {
    var go: Bool
    @State private var start = Date()
    private let bits: [(x: CGFloat, delay: Double, speed: Double, color: Color, spin: Double, size: CGFloat)] = (0..<70).map { _ in
        (CGFloat.random(in: 0...1), Double.random(in: 0...0.6), Double.random(in: 0.5...1.1),
         [Theme.gold, Theme.red, Theme.teal, Theme.green, Theme.plum, .white].randomElement()!, Double.random(in: -6...6), CGFloat.random(in: 7...13))
    }
    var body: some View {
        TimelineView(.animation(paused: !go)) { tl in
            let t = tl.date.timeIntervalSince(start)
            Canvas { ctx, size in
                for b in bits {
                    let tt = t - b.delay
                    guard tt > 0, tt < 3.2 else { continue }
                    let y = -20 + tt * b.speed * size.height * 0.55 + 0.5 * 160 * tt * tt
                    let x = b.x * size.width + sin(tt * 3 + b.spin) * 22
                    var c = ctx
                    c.translateBy(x: x, y: y); c.rotate(by: .radians(tt * b.spin))
                    c.fill(Path(CGRect(x: -b.size / 2, y: -b.size / 4, width: b.size, height: b.size / 2)), with: .color(b.color))
                }
            }
        }
        .onAppear { start = Date() }
    }
}
