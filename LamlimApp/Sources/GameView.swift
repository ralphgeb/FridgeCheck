import SwiftUI

struct GameScreen: View {
    @StateObject var model: GameModel
    @ObservedObject var progress = Progress.shared
    var onHome: () -> Void
    var onNext: () -> Void
    var onRetry: () -> Void

    var body: some View {
        GeometryReader { g in
            ZStack {
                Theme.tealDark.ignoresSafeArea()
                StarPattern(color: .white.opacity(0.06)).ignoresSafeArea()
                VStack(spacing: 8) {
                    TopBar(level: model.level, coins: progress.coins, onPause: { withAnimation(.spring) { model.state = .paused } })
                        .padding(.horizontal, 14)
                    BasketsRow(model: model).padding(.horizontal, 12)
                    TrayView(model: model).padding(.horizontal, 10)
                    PileArea(model: model)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Theme.night, lineWidth: 3))
                        .padding(.horizontal, 8)
                    BoosterBar(model: model).padding(.horizontal, 22).padding(.bottom, max(4, g.safeAreaInsets.bottom > 0 ? 0 : 8))
                }
                if model.tutorial && model.state == .playing { TutorialLayer(model: model).allowsHitTesting(false) }
                FlightsLayer(model: model).allowsHitTesting(false)
                PopsLayer(model: model).allowsHitTesting(false)
                overlay
            }
            .coordinateSpace(.named("game"))
        }
    }

    @ViewBuilder private var overlay: some View {
        switch model.state {
        case .won: WinPanel(model: model, onNext: onNext, onHome: onHome).transition(.opacity)
        case .lost: LosePanel(model: model, onRetry: onRetry, onHome: onHome).transition(.opacity)
        case .paused: PausePanel(model: model, onHome: onHome).transition(.opacity)
        case .playing: EmptyView()
        }
    }
}

// MARK: - Top bar

struct TopBar: View {
    let level: Level
    let coins: Int
    var onPause: () -> Void
    var body: some View {
        HStack {
            Button(action: onPause) {
                Image(systemName: "pause.fill").font(.system(size: 20, weight: .black)).foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Theme.teal)).overlay(Circle().strokeBorder(Theme.night, lineWidth: 3))
            }
            .buttonStyle(.plain)
            Spacer()
            VStack(spacing: -6) {
                StrokeText(text: "المستوى \(ar(level.index + 1))", size: 30)
                if level.hard {
                    Text("صعب 🔥").font(Theme.body(14, .heavy)).foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 1)
                        .background(Capsule().fill(Theme.red)).overlay(Capsule().strokeBorder(Theme.night, lineWidth: 2))
                } else {
                    Text(level.room.name).font(Theme.body(14, .bold)).foregroundStyle(.white.opacity(0.85))
                }
            }
            Spacer()
            CoinPill(coins: coins)
        }
    }
}

// MARK: - Baskets

struct BasketsRow: View {
    @ObservedObject var model: GameModel
    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<3, id: \.self) { s in
                BasketView(basket: model.board.slots[s], bump: model.basketBump[s])
                    .id(model.basketGen[s])
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .scale(scale: 0.4).combined(with: .opacity)))
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("game")) } action: { model.basketFrames[s] = $0 }
            }
        }
        .frame(height: 104)
    }
}

/// A woven palm-leaf basket with a Sadu band, showing what it wants and how many.
struct BasketView: View {
    let basket: Basket?
    let bump: Int
    @State private var pulse = false

    var body: some View {
        ZStack(alignment: .top) {
            if let b = basket {
                WovenBasket(done: b.closing)
                    .frame(height: 70).padding(.top, 30)
                StickerView(id: b.spec.kind).frame(width: 58, height: 58)
                    .scaleEffect(pulse ? 1.18 : 1)
                    .offset(y: 2)
                VStack {
                    Spacer()
                    if b.closing {
                        Image(systemName: "checkmark").font(.system(size: 24, weight: .black)).foregroundStyle(.white)
                            .frame(width: 38, height: 38).background(Circle().fill(Theme.green)).overlay(Circle().strokeBorder(Theme.night, lineWidth: 3))
                            .transition(.scale.combined(with: .opacity))
                            .padding(.bottom, 8)
                    } else {
                        StrokeText(text: "\(ar(b.have))/\(ar(b.spec.need))", size: 24, width: 2.5).padding(.bottom, 10)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                }
            } else {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white.opacity(0.08))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.25), style: StrokeStyle(lineWidth: 2, dash: [6, 6])))
                    .padding(.top, 30)
            }
        }
        .frame(maxWidth: .infinity)
        .scaleEffect(pulse ? 1.06 : 1, anchor: .bottom)
        .animation(.spring(response: 0.25, dampingFraction: 0.45), value: pulse)
        .animation(.spring(response: 0.3), value: basket?.closing)
        .onChange(of: bump) { _, _ in
            pulse = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { pulse = false }
        }
    }
}

struct WovenBasket: View {
    var done = false
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            var body = Path()
            body.move(to: CGPoint(x: 4, y: 8)); body.addLine(to: CGPoint(x: w - 4, y: 8))
            body.addLine(to: CGPoint(x: w - 12, y: h - 4)); body.addQuadCurve(to: CGPoint(x: 12, y: h - 4), control: CGPoint(x: w / 2, y: h + 2))
            body.closeSubpath()
            ctx.fill(body, with: .color(Color(hex: 0xE0A65A)))
            var g = ctx; g.clip(to: body)
            // weave
            var y: CGFloat = 12, row = 0
            while y < h {
                var x: CGFloat = row % 2 == 0 ? 0 : 7
                while x < w { g.fill(Path(roundedRect: CGRect(x: x, y: y, width: 10, height: 5), cornerRadius: 2), with: .color(Color(hex: 0xC4843A))); x += 14 }
                y += 8; row += 1
            }
            // Sadu band
            let band = h * 0.42
            g.fill(Path(CGRect(x: 0, y: band, width: w, height: 13)), with: .color(Color(hex: 0xB8322F)))
            var x: CGFloat = 0, flip = false
            while x < w {
                var t = Path()
                if flip { t.move(to: CGPoint(x: x, y: band + 2)); t.addLine(to: CGPoint(x: x + 10, y: band + 2)); t.addLine(to: CGPoint(x: x + 5, y: band + 11)) }
                else { t.move(to: CGPoint(x: x, y: band + 11)); t.addLine(to: CGPoint(x: x + 10, y: band + 11)); t.addLine(to: CGPoint(x: x + 5, y: band + 2)) }
                t.closeSubpath()
                g.fill(t, with: .color(flip ? .white : Color(hex: 0x1F1A17)))
                x += 10; flip.toggle()
            }
            if done { g.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.green.opacity(0.35))) }
            ctx.stroke(body, with: .color(Theme.night), lineWidth: 3)
            // rim
            let rim = Path(roundedRect: CGRect(x: 0, y: 2, width: w, height: 12), cornerRadius: 6)
            ctx.fill(rim, with: .color(Color(hex: 0xC4843A)))
            ctx.stroke(rim, with: .color(Theme.night), lineWidth: 3)
        }
    }
}

// MARK: - The tray (a brass serving tray)

struct TrayView: View {
    @ObservedObject var model: GameModel
    @State private var shake: CGFloat = 0

    var body: some View {
        let cap = model.board.trayCap
        HStack(spacing: 5) {
            ForEach(0..<cap, id: \.self) { i in
                ZStack {
                    Circle().fill(Color(hex: 0x8A5A1A).opacity(0.55))
                        .overlay(Circle().strokeBorder(Color(hex: 0x6B4410).opacity(0.5), lineWidth: 2))
                    if i < model.board.tray.count {
                        StickerView(id: model.board.items[model.board.tray[i]].kind).padding(1)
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
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(
            Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFD66B), Color(hex: 0xE5A32E)], startPoint: .top, endPoint: .bottom))
                .overlay(Capsule().strokeBorder(Color(hex: 0xFFF0B8), lineWidth: 2).padding(4))
                .overlay(Capsule().strokeBorder(Theme.night, lineWidth: 3))
        )
        .background(Capsule().fill(Color(hex: 0xB27416)).overlay(Capsule().strokeBorder(Theme.night, lineWidth: 3)).offset(y: 5))
        .frame(height: 62)
        .overlay(alignment: .center) {
            if model.board.tray.count >= cap - 1 && model.state == .playing {
                Capsule().strokeBorder(Theme.red, lineWidth: 4).opacity(0.85)
                    .shadow(color: Theme.red, radius: 8)
                    .allowsHitTesting(false)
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

// MARK: - The pile

struct PileArea: View {
    @ObservedObject var model: GameModel
    var body: some View {
        GeometryReader { g in
            let scale = min(g.size.width / Level.size.width, g.size.height / Level.size.height)
            let ox = (g.size.width - Level.size.width * scale) / 2
            let oy = (g.size.height - Level.size.height * scale) / 2
            ZStack(alignment: .topLeading) {
                RoomBackdrop(style: model.level.room.style)
                ForEach(model.board.items.sorted { $0.z < $1.z }) { it in
                    if model.board.present[it.id] {
                        PileSticker(item: it, scale: scale, hinted: model.hint == it.id)
                            .position(x: ox + it.center.x * scale, y: oy + it.center.y * scale)
                            .transition(.identity)
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture(coordinateSpace: .named("game")).onEnded { v in model.tap(at: v.location) })
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("game")) } action: { f in
                model.pileScale = scale
                model.pileOrigin = CGPoint(x: f.minX + ox, y: f.minY + oy)
            }
            .onAppear {
                let f = g.frame(in: .named("game"))
                model.pileScale = scale
                model.pileOrigin = CGPoint(x: f.minX + ox, y: f.minY + oy)
            }
        }
    }
}

struct PileSticker: View {
    let item: PileItem
    let scale: CGFloat
    let hinted: Bool
    @State private var wiggle = false
    var body: some View {
        StickerView(id: item.kind)
            .frame(width: item.size * scale * 1.32, height: item.size * scale * 1.32)
            .rotationEffect(.degrees(item.rotation + (hinted && wiggle ? 10 : 0)))
            .scaleEffect(hinted && wiggle ? 1.12 : 1)
            .animation(hinted ? .easeInOut(duration: 0.18).repeatCount(7, autoreverses: true) : .default, value: wiggle)
            .onChange(of: hinted) { _, h in wiggle = h }
            .allowsHitTesting(false)
    }
}

// MARK: - Level 1: a pointing hand and one line of help

struct TutorialLayer: View {
    @ObservedObject var model: GameModel
    @State private var press = false
    var body: some View {
        ZStack {
            if let h = model.hint, model.board.present[h] {
                let p = model.screen(model.board.items[h].center)
                Text("👆").font(.system(size: 54))
                    .scaleEffect(press ? 0.86 : 1)
                    .position(x: p.x + 14, y: p.y + 42 + (press ? -6 : 0))
                    .onAppear { withAnimation(.easeInOut(duration: 0.5).repeatForever()) { press = true } }
            }
            VStack {
                Spacer()
                Text(model.board.tray.isEmpty ? "اضغط على الأغراض اللي تطلبها السلال" : "انتبه! لو امتلت الصينية تخسر")
                    .font(Theme.body(18, .heavy)).foregroundStyle(.white)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Capsule().fill(Theme.night.opacity(0.85)))
                    .padding(.bottom, 110)
            }
        }
    }
}

// MARK: - Flying things and floating words

struct FlightsLayer: View {
    @ObservedObject var model: GameModel
    var body: some View {
        ZStack {
            ForEach(model.flights) { f in
                StickerView(id: f.kind)
                    .modifier(ArcMove(t: f.arrived ? 1 : 0, from: f.from, to: f.to, fromSize: f.fromSize * 1.32, toSize: f.toSize, rotation: f.fromRotation))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Moves along a little arc, shrinking to fit where it lands.
struct ArcMove: ViewModifier, Animatable {
    var t: CGFloat
    let from: CGPoint, to: CGPoint
    let fromSize: CGFloat, toSize: CGFloat
    let rotation: Double
    var animatableData: CGFloat { get { t } set { t = newValue } }

    func body(content: Content) -> some View {
        let lift = -min(120, abs(to.y - from.y) * 0.35 + 40) * sin(.pi * t)
        let x = from.x + (to.x - from.x) * t
        let y = from.y + (to.y - from.y) * t + lift
        let pop = 1 + 0.25 * sin(.pi * min(1, t * 2.2))
        let s = (fromSize + (toSize - fromSize) * t) * (t < 0.45 ? pop : 1)
        return content
            .frame(width: s, height: s)
            .rotationEffect(.degrees(rotation * (1 - t)))
            .position(x: x, y: y)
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

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            Confetti(go: burst).ignoresSafeArea().allowsHitTesting(false)
            VStack(spacing: 14) {
                StrokeText(text: "رتّبتها!", size: 60, fill: Theme.gold, width: 4)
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
        .onAppear {
            burst = true
            for i in 0..<3 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35 + Double(i) * 0.28) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { shown = i + 1 }
                    if i < model.starsEarned { Sound.shared.play(.coin); Haptics.tap() }
                }
            }
        }
    }
}

struct LosePanel: View {
    @ObservedObject var model: GameModel
    @ObservedObject var progress = Progress.shared
    var onRetry: () -> Void
    var onHome: () -> Void
    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 14) {
                StrokeText(text: "الصينية امتلت!", size: 46, fill: .white, stroke: Theme.redDeep, width: 4)
                Panel {
                    VStack(spacing: 12) {
                        Text("خذ خانة زيادة وكمّل؟").font(Theme.body(20, .heavy)).foregroundStyle(Theme.ink)
                        Button {
                            if progress.slot > 0 { progress.slot -= 1; model.addSlot() }
                            else if progress.coins >= 120 { withAnimation { progress.coins -= 120 }; model.addSlot() }
                            else { Haptics.fail() }
                        } label: {
                            HStack(spacing: 8) {
                                StrokeText(text: "كمّل", size: 28)
                                if progress.slot > 0 {
                                    Text("(\(ar(progress.slot)) خانة)").font(Theme.body(15, .heavy)).foregroundStyle(.white)
                                } else {
                                    HStack(spacing: 3) { Text("١٢٠").font(Theme.body(17, .heavy)).foregroundStyle(.white); CoinIcon().frame(width: 22, height: 22) }
                                }
                            }
                        }
                        .buttonStyle(GameButtonStyle())
                        .opacity(progress.slot > 0 || progress.coins >= 120 ? 1 : 0.5)
                        Button(action: onRetry) { StrokeText(text: "من جديد", size: 26) }
                            .buttonStyle(GameButtonStyle(fill: Theme.teal, edge: Theme.tealDeep, height: 56))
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
