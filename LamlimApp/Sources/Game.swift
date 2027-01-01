import SwiftUI

/// Something flying from the pile (or the tray) to a basket or the tray.
struct Flight: Identifiable, Equatable {
    let id = UUID()
    let kind: String            // the drawing that flies
    let from: CGPoint
    let to: CGPoint
    let fromSize: CGFloat
    let toSize: CGFloat
    let fromRotation: Double
    var flip = false
    var arrived = false
}

/// You tapped something with other things lying on it.
struct BlockedNote: Equatable {
    let id = UUID()
    let item: Int
}

/// Floating words of praise and "+1"s.
struct Pop: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let at: CGPoint
    var big = false
}

@MainActor
final class GameModel: ObservableObject {
    enum State { case playing, won, lost, paused, rescue }

    let level: Level
    @Published var board: Board
    @Published var state: State = .playing
    @Published var flights: [Flight] = []
    @Published var pops: [Pop] = []
    @Published var basketBump = [0, 0, 0]
    @Published var basketGen = [0, 0, 0]
    @Published var hint: Int?
    @Published var shakeTray = 0
    @Published var extraSlotUsed = false
    @Published var starsEarned = 0
    @Published var reward = 0
    @Published var checks: [Pop] = []          // green ticks left where something was picked up
    @Published var blocked: BlockedNote?
    let roomInfo: RoomArtInfo

    // where things are on screen ("game" coordinate space), reported by the views
    var pileOrigin: CGPoint = .zero
    var gameOrigin: CGPoint = .zero      // the game screen's top-left in window coordinates
    var pileScale: CGFloat = 1
    var basketFrames: [CGRect] = Array(repeating: .zero, count: 3)
    var trayFrames: [CGRect] = []

    private var peakTray = 0
    private let startedAt = Date()
    private var combo = 0
    private var lastCorrect = Date.distantPast
    private var lastTrayItem: Int?
    private var idleTask: Task<Void, Never>?
    var flightTime: Double { CommandLine.arguments.contains("-slowfly") ? 3 : 0.42 }

    init(level: Level) {
        self.level = level
        board = Board(level)
        ArtStore.shared.preload(Array(Set(level.items.map(\.art))))
        roomInfo = ArtStore.shared.room(level.room.art).1
        board.blockers = computeBlockers()
        scheduleHint()
    }

    // MARK: Coordinates

    // pileOrigin: the room picture's top-left on screen; pileScale: screen points per picture point
    func screen(_ p: CGPoint) -> CGPoint { CGPoint(x: pileOrigin.x + p.x * pileScale, y: pileOrigin.y + p.y * pileScale) }
    func reference(_ p: CGPoint) -> CGPoint { CGPoint(x: (p.x - pileOrigin.x) / pileScale, y: (p.y - pileOrigin.y) / pileScale) }

    /// An item's picture frame on the room picture (picture points).
    func frame(_ i: Int) -> CGRect { Blockers.frame(board.items[i], roomInfo) }
    /// Items share the room's real scale (centimetres), drawn larger than life (like toys in a doll's house) so they are easy to see and tap.
    var itemZoom: CGFloat { roomInfo.zoom * roomInfo.itemScale }
    private func computeBlockers() -> [[Int]] { Blockers.compute(board.items, roomInfo) }
    func screenCenter(_ i: Int) -> CGPoint { let f = frame(i); return screen(CGPoint(x: f.midX, y: f.midY)) }
    func screenSize(_ i: Int) -> CGFloat { let f = frame(i); return max(f.width, f.height) * pileScale }

    /// The front-most item whose drawing covers this picture point. Tries an exact hit first, then a finger-sized one.
    func hit(_ p: CGPoint) -> Int? {
        let order = board.items.indices.filter { board.present[$0] }.sorted { board.items[$0].order > board.items[$1].order }
        let z = itemZoom
        for slack: CGFloat in [0, 4] {
            for i in order {
                let f = frame(i)
                guard f.insetBy(dx: -slack * z - f.width * 0.2, dy: -slack * z - f.height * 0.2).contains(p) else { continue }
                let art = ArtStore.shared.item(board.items[i].art)
                if art.solid(at: CGPoint(x: (p.x - f.minX) / z, y: (p.y - f.minY) / z), slack: slack, flip: board.items[i].flip, tilt: board.items[i].tilt) { return i }
            }
        }
        return nil
    }

    func traySlotCenter(_ i: Int) -> CGPoint {
        guard i < trayFrames.count else { return trayFrames.last.map { CGPoint(x: $0.midX, y: $0.midY) } ?? .zero }
        let f = trayFrames[i]
        return CGPoint(x: f.midX, y: f.midY)
    }
    var traySlotSize: CGFloat { (trayFrames.first?.width ?? 40) * 0.92 }

    // MARK: Playing

    func tap(at screenPoint: CGPoint) { tap(picture: reference(screenPoint)) }

    /// A tap at a point on the room picture (picture points).
    func tap(picture p: CGPoint) {
        guard state == .playing else { return }
        guard let i = hit(p) else { return }
        guard board.free(i) else { blockedTap(i); return }
        pick(i)
    }

    /// Something else is lying on it: a sad face, a little shake and a note.
    func blockedTap(_ i: Int) {
        Haptics.thud()
        Sound.shared.play(.fail, volume: 0.25)
        let note = BlockedNote(item: i)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { blocked = note }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            if self.blocked == note { withAnimation(.easeOut(duration: 0.25)) { self.blocked = nil } }
        }
    }

    private func pick(_ i: Int, fromMagnet: Bool = false) {
        let item = board.items[i]
        guard let dest = board.route(item.kind) else {
            shakeTray += 1; Haptics.thud(); Sound.shared.play(.fail, volume: 0.3)
            checkStuck()
            return
        }
        hint = nil
        scheduleHint()
        board.present[i] = false
        Sound.shared.play(.pick)
        Haptics.tap()
        let from = screenCenter(i)
        let size = screenSize(i)
        let tick = Pop(text: "", at: from)
        checks.append(tick)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { self.checks.removeAll { $0.id == tick.id } }
        switch dest {
        case .basket(let s):
            let now = Date()
            combo = now.timeIntervalSince(lastCorrect) < 2.2 ? combo + 1 : 1
            lastCorrect = now
            fly(item.art, from: from, size: size, rotation: item.tilt, flip: item.flip, to: basketCenter(s), toSize: 40) { [weak self] in
                self?.landBasket(s)
            }
            if combo >= 3 && !fromMagnet { praise(combo) }
        case .tray:
            combo = 0
            // the space it will sit in: next to others of its kind, or after everything else
            let slot = board.tray.lastIndex(where: { board.items[$0].kind == item.kind }).map { $0 + 1 } ?? board.tray.count + board.trayIncoming - 1
            fly(item.art, from: from, size: size, rotation: item.tilt, flip: item.flip, to: traySlotCenter(slot), toSize: traySlotSize) { [weak self] in
                guard let self else { return }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { self.board.land(inTray: i) }
                self.lastTrayItem = i
                self.peakTray = max(self.peakTray, self.board.tray.count)
                Sound.shared.play(.tray)
                Haptics.soft()
                // a basket for it may have appeared while it was flying
                if let k = self.board.tray.firstIndex(of: i) {
                    var s: Int?
                    withAnimation(.spring(response: 0.3)) { s = self.board.claim(i) }
                    if let s {
                        self.fly(item.art, from: self.traySlotCenter(k), size: self.traySlotSize, rotation: 0, to: self.basketCenter(s), toSize: 40) { self.landBasket(s) }
                        return
                    }
                }
                self.checkStuck()
            }
        }
    }

    private func basketCenter(_ s: Int) -> CGPoint {
        let f = basketFrames[s]
        let h = f.width * 104 / 120
        return CGPoint(x: f.midX, y: f.maxY - h * 0.7)
    }

    private func fly(_ kind: String, from: CGPoint, size: CGFloat, rotation: Double, flip: Bool = false, to: CGPoint, toSize: CGFloat, done: @escaping () -> Void) {
        let f = Flight(kind: kind, from: from, to: to, fromSize: size, toSize: toSize, fromRotation: rotation, flip: flip)
        flights.append(f)
        DispatchQueue.main.asyncAfter(deadline: .now() + flightTime) {
            self.flights.removeAll { $0.id == f.id }
            done()
        }
    }

    private func landBasket(_ s: Int) {
        guard board.slots[s] != nil else { return }
        let done = board.land(inBasket: s)
        basketBump[s] += 1
        Sound.shared.play(.basket(board.slots[s]?.have ?? 0))
        Haptics.soft()
        if done { closeBasket(s) } else { checkStuck() }
    }

    private func closeBasket(_ s: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            Sound.shared.play(.basketDone)
            Haptics.success()
            let f = self.basketFrames[s]
            self.pops.append(Pop(text: Self.praiseWords.randomElement()!, at: CGPoint(x: f.midX, y: f.minY - 10)))
            self.clearPops()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            var moving: [Int] = []
            let before = self.board.tray
            withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                moving = self.board.replace(s)
                self.basketGen[s] += 1
            }
            if self.board.slots[s] != nil { Sound.shared.play(.whoosh, volume: 0.6) }
            self.jump(moving, from: before, into: s)
            if self.board.cleared { self.win() } else { self.checkStuck() }
        }
    }

    /// Things waiting in the tray jump into a new basket, each from the tray space it was sitting in.
    private func jump(_ moving: [Int], from before: [Int], into s: Int) {
        for (k, item) in moving.enumerated() {
            let from = traySlotCenter(before.firstIndex(of: item) ?? k)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25 + Double(k) * 0.08) {
                self.fly(self.board.items[item].art, from: from, size: self.traySlotSize, rotation: 0, to: self.basketCenter(s), toSize: 40) {
                    self.landBasket(s)
                }
            }
        }
    }

    private func checkStuck() {
        guard state == .playing else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            guard self.state == .playing, self.board.stuck, self.flights.isEmpty else { return }
            Sound.shared.play(.fail)
            Haptics.fail()
            Analytics.shared.log("tray_full", level: self.level.index + 1)
            withAnimation(.spring) { self.state = .rescue }
        }
    }

    private func win() {
        guard state == .playing else { return }
        starsEarned = peakTray <= 5 ? 3 : peakTray <= 6 ? 2 : 1
        Analytics.shared.log("level_win", level: level.index + 1, num: Date().timeIntervalSince(startedAt).rounded(), str: "\(starsEarned)")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            self.reward = Progress.shared.finish(level: self.level.index, stars: self.starsEarned)
            Level.prepare(self.level.index + 1)
            Sound.shared.play(.win)
            Haptics.success()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { self.state = .won }
        }
    }

    // MARK: Autoplay (screenshots and testing)

    /// Plays good moves by "tapping" the item's centre on screen, which also checks the tap coordinates.
    func autoplay(_ moves: Int, every: Double = 0.16) {
        guard moves > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + every) {
            guard self.state == .playing, let i = Solver.nextMove(self.board) else { return }
            let c = self.screenCenter(i)
            if self.hit(self.reference(c)) == i { self.tap(at: c) } else { self.pick(i) }
            self.autoplay(moves - 1, every: every)
        }
    }

    /// Taps things nobody wants yet, to fill the tray (for the lose screenshot).
    func blunder(_ moves: Int) {
        guard moves > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            guard self.state == .playing else { return }
            let wanted = Set(self.board.slots.compactMap { $0?.spec.kind })
            guard let i = self.board.items.indices.first(where: { self.board.present[$0] && self.board.free($0) && !wanted.contains(self.board.items[$0].kind) }) else { return }
            self.pick(i)
            self.blunder(moves - 1)
        }
    }

    /// For screenshots: tap something that has other things on it.
    func demoBlocked() {
        let onScreen = board.items.indices.filter { i in
            let c = screenCenter(i)
            return board.present[i] && !board.free(i) && c.x > 40 && c.x < 360
        }
        if let i = onScreen.last { blockedTap(i) }
    }

    var tutorial: Bool { level.index == 0 }

    // MARK: Words of praise (Gulf and everyday Arabic)

    static var praiseWords: [String] {
        Lang.english ? ["Nice!", "Awesome!", "Wow!", "Great!", "Perfect!", "Legendary!", "Hero!", "Sweet!"]
                     : ["كفو!", "رهيب!", "يا سلام!", "عاش!", "ممتاز!", "أسطوري!", "بطل!", "تمام!"]
    }

    private func praise(_ n: Int) {
        let w = n >= 8 ? t("أسطوري! ×\(ar(n))", "Legendary! ×\(ar(n))") : n >= 5 ? t("رهيب! ×\(ar(n))", "Awesome! ×\(ar(n))") : t("كومبو ×\(ar(n))", "Combo ×\(ar(n))")
        let c = CGPoint(x: (basketFrames[0].minX + basketFrames[2].maxX) / 2, y: (trayFrames.first?.minY ?? 600) - 50)
        pops.removeAll { $0.big }
        pops.append(Pop(text: w, at: c, big: true))
        clearPops()
    }

    private func clearPops() {
        let ids = Set(pops.map(\.id))
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { self.pops.removeAll { ids.contains($0.id) } }
    }

    // MARK: Hints: if you're stuck for a while, something you need gives a little wiggle

    private func scheduleHint() {
        idleTask?.cancel()
        let wait = tutorial ? 0.8 : 9
        idleTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled, let self, self.state == .playing else { return }
            let wanted = Set(self.board.slots.compactMap { $0.flatMap { $0.full || $0.closing ? nil : $0.spec.kind } })
            let candidates = self.board.items.indices.filter { self.board.present[$0] && self.board.free($0) && wanted.contains(self.board.items[$0].kind) }
            self.hint = candidates.max { self.board.items[$0].order < self.board.items[$1].order }
        }
    }

    // MARK: Boosters

    /// Put the last thing you parked in the tray back on the pile.
    func useUndo() -> Bool {
        guard state == .playing, let i = lastTrayItem, let k = board.tray.firstIndex(of: i) else { return false }
        let from = traySlotCenter(k)
        withAnimation(.spring(response: 0.3)) { board.tray.remove(at: k) }
        lastTrayItem = nil
        Sound.shared.play(.whoosh)
        let it = board.items[i]
        fly(it.art, from: from, size: traySlotSize, rotation: 0, to: screenCenter(i), toSize: screenSize(i)) {
            withAnimation(.spring(response: 0.3)) { self.board.present[i] = true }
        }
        return true
    }

    /// Pulls what the most-finished basket still needs, even from deep in the pile.
    func useMagnet() -> Bool {
        guard state == .playing,
              let s = board.slots.indices.filter({ board.slots[$0] != nil && !board.slots[$0]!.closing && !board.slots[$0]!.full })
                .max(by: { board.slots[$0]!.have < board.slots[$1]!.have }) else { return false }
        let b = board.slots[s]!
        var left = b.spec.need - b.have - b.incoming
        Sound.shared.play(.unlock)
        // from the tray first
        let inTray = board.tray.filter { board.items[$0].kind == b.spec.kind }.prefix(left)
        for item in inTray {
            let k = board.tray.firstIndex(of: item)!
            let from = traySlotCenter(k)
            withAnimation(.spring(response: 0.3)) { board.tray.remove(at: k) }
            board.slots[s]!.incoming += 1
            fly(board.items[item].art, from: from, size: traySlotSize, rotation: 0, to: basketCenter(s), toSize: 40) { self.landBasket(s) }
            left -= 1
        }
        let fromPile = board.items.indices.filter { board.present[$0] && board.items[$0].kind == b.spec.kind }
            .sorted { board.items[$0].order > board.items[$1].order }.prefix(left)
        for (n, i) in fromPile.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(n) * 0.12) { self.pick(i, fromMagnet: true) }
        }
        return true
    }

    /// One more space in the tray for this level (the booster works once per level).
    func useExtraSlot() -> Bool {
        guard !extraSlotUsed, state == .playing else { return false }
        extraSlotUsed = true
        addSlot()
        return true
    }

    /// One more tray space.
    func addSlot() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { board.trayCap = min(Level.trayMax + 1, board.trayCap + 1) }
        Sound.shared.play(.unlock)
        Haptics.success()
        if state == .rescue { withAnimation(.spring) { state = .playing } }
    }

    // MARK: Watching an ad to open things up

    /// A locked tray space: watch an ad, it opens.
    func unlockTraySpace() {
        guard board.trayCap < Level.trayMax else { return }
        Ads.shared.rewarded("tray_space") { [weak self] in self?.addSlot() }
    }

    /// The third basket: watch an ad, it opens and takes the next box in line.
    func unlockBasket() {
        guard board.thirdLocked else { return }
        Ads.shared.rewarded("basket") { [weak self] in
            guard let self else { return }
            let before = self.board.tray
            var moving: [Int] = []
            withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                moving = self.board.unlockThird()
                self.basketGen[2] += 1
            }
            Sound.shared.play(.unlock)
            Haptics.success()
            self.jump(moving, from: before, into: 2)
        }
    }

    // MARK: The tray filled up: send some things back to the room and keep going

    static let rescueCoins = 900

    /// Puts the last `n` things in the tray back where they were lying, and play goes on.
    func giveBack(_ n: Int) {
        let before = board.tray
        var back: [Int] = []
        withAnimation(.spring(response: 0.35)) { back = board.giveBack(n); state = .playing }
        lastTrayItem = nil
        Sound.shared.play(.whoosh)
        for (k, i) in back.enumerated() {
            let from = traySlotCenter(before.firstIndex(of: i) ?? 0)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2 + Double(k) * 0.1) {
                self.fly(self.board.items[i].art, from: from, size: self.traySlotSize, rotation: 0, to: self.screenCenter(i), toSize: self.screenSize(i)) {
                    withAnimation(.spring(response: 0.3)) { self.board.present[i] = true }
                }
            }
        }
        scheduleHint()
    }

    func rescueWithAd() {
        Analytics.shared.log("rescue", level: level.index + 1, str: "ad")
        Ads.shared.rewarded("rescue") { [weak self] in self?.giveBack(1) }
    }

    /// Returns false if there aren't enough coins (the store opens instead).
    func rescueWithCoins() -> Bool {
        guard Progress.shared.coins >= Self.rescueCoins else { return false }
        withAnimation { Progress.shared.coins -= Self.rescueCoins }
        Sound.shared.play(.coin)
        Analytics.shared.log("rescue", level: level.index + 1, num: Double(Self.rescueCoins), str: "coins")
        giveBack(3)
        return true
    }

    func giveUp() {
        Analytics.shared.log("level_lose", level: level.index + 1, num: Date().timeIntervalSince(startedAt).rounded())
        withAnimation(.spring) { state = .lost }
    }
}
