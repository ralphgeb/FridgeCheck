import SwiftUI
import MapKit

/// The Plan tab: the map, and a panel with the form or the walk.
/// On an iPhone (and the narrow Duo layouts) the panel rises over the bottom of the map; on the opened Duo held
/// sideways, map and panel stand side by side.
struct PlanScreen: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.tabBarSpace) private var tabBarSpace
    var split: Bool
    var rail: Bool
    @State private var panelHeight: CGFloat = 380

    var body: some View {
        if split {
            HStack(spacing: 0) {
                map(insets: EdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24))
                    .overlay(alignment: .top) { banner }
                panel(bottom: 20).frame(width: Layout.panelWidth)
                    .background(Theme.card.ignoresSafeArea())
            }
        } else {
            GeometryReader { g in
                ZStack(alignment: .bottom) {
                    map(insets: EdgeInsets(top: g.safeAreaInsets.top + 12, leading: 18, bottom: panelHeight + 10, trailing: 18))
                        .ignoresSafeArea(edges: .top)
                        .overlay(alignment: .top) { banner }
                    panel(bottom: tabBarSpace + 18)
                        .frame(maxHeight: g.size.height * (model.phase == .form ? 0.64 : 0.7))
                        .fixedSize(horizontal: false, vertical: true)
                        .background(Theme.card)
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous))
                        .shadow(color: .black.opacity(0.08), radius: 24, y: -4)
                        .background(GeometryReader { p in Color.clear.onAppear { panelHeight = p.size.height }.onChange(of: p.size.height) { _, h in panelHeight = h } })
                }
                .ignoresSafeArea(edges: .bottom)
            }
        }
    }

    private func map(insets: EdgeInsets) -> some View {
        RouteMap(plan: model.plan, from: model.useMyLocation && model.phase == .form ? nil : model.from, to: model.to,
                 me: model.location.location?.coordinate, insets: insets, showMe: model.location.authorized)
    }

    @ViewBuilder private var banner: some View {
        if model.phase == .live, let live = model.live {
            LiveBanner(live: live).padding(.horizontal, 14).padding(.top, 6)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private func panel(bottom: CGFloat) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Capsule().fill(Theme.line).frame(width: 38, height: 5).padding(.top, 9).padding(.bottom, 14)
                        .opacity(split ? 0 : 1)
                    Group {
                        switch model.phase {
                        case .form: PlannerForm()
                        case .planning: PlanningView()
                        case .result, .live: ResultView()
                        }
                    }
                    .padding(.horizontal, 20)
                    Color.clear.frame(height: bottom).id("bottom")
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .animation(.spring(response: 0.45, dampingFraction: 0.88), value: model.phase)
            .onAppear {
                if Demo.scrollToBottom { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("bottom", anchor: .bottom) } }
            }
        }
    }
}

// MARK: - Form

struct PlannerForm: View {
    @EnvironmentObject var model: AppModel
    @StateObject private var fromSearch = PlaceSearch()
    @StateObject private var toSearch = PlaceSearch()
    @State private var fromText = ""
    @State private var toText = ""
    @FocusState private var focus: Field?
    enum Field { case from, to }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Eyebrow("Longway")
                        if WalkLog.shared.streak > 1 {
                            Label("\(WalkLog.shared.streak) days", systemImage: "flame.fill")
                                .font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.walk)
                                .padding(.horizontal, 8).padding(.vertical, 3).background(Theme.walkSoft, in: Capsule())
                        }
                    }
                    Text("Where are you\nwalking today?").font(Theme.display(28, .bold)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Fox(mood: .happy).frame(width: 84, height: 84)
            }

            VStack(spacing: 0) {
                fieldRow(icon: "circle.fill", tint: Theme.walk) {
                    if model.useMyLocation && focus != .from {
                        Button { model.useMyLocation = false; focus = .from } label: {
                            HStack {
                                Text("Where you are").foregroundStyle(Theme.ink)
                                Spacer()
                                Image(systemName: "location.fill").font(.footnote).foregroundStyle(Theme.walk)
                            }
                        }
                    } else {
                        HStack {
                            TextField("From: street, place or postcode", text: $fromText).focused($focus, equals: .from)
                                .onChange(of: fromText) { _, v in fromSearch.query = v }
                            Button { model.useMyLocation = true; fromText = ""; focus = nil } label: {
                                Image(systemName: "location").foregroundStyle(Theme.muted)
                            }
                            .accessibilityLabel("Start from where you are")
                        }
                    }
                }
                if focus == .from { Suggestions(search: fromSearch) { p in model.from = p; fromText = p.name; focus = .to } }
                Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 50)
                fieldRow(icon: "flag.fill", tint: Theme.ink) {
                    TextField("To: where are you going?", text: $toText).focused($focus, equals: .to)
                        .onChange(of: toText) { _, v in toSearch.query = v }
                }
                if focus == .to { Suggestions(search: toSearch) { p in model.to = p; toText = p.name; focus = nil } }
            }
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Arrive by").font(.subheadline.weight(.semibold))
                        Text(timeLeft).font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    DatePicker("", selection: $model.deadline, in: Date()..., displayedComponents: .hourAndMinute)
                        .labelsHidden().tint(Theme.walk)
                }
                HStack(spacing: 8) {
                    ForEach([30, 45, 60, 90], id: \.self) { m in
                        let on = abs(model.deadline.timeIntervalSince(AppModel.roundedNow(plus: m))) < 60
                        Button { withAnimation(.snappy) { model.deadline = AppModel.roundedNow(plus: m) } } label: {
                            Text(m < 60 ? "\(m) min" : m == 60 ? "1 h" : "1 h 30")
                                .font(.system(size: 14, weight: .semibold))
                                .frame(maxWidth: .infinity).padding(.vertical, 9)
                                .background(on ? Theme.ink : Theme.card, in: Capsule())
                                .foregroundStyle(on ? .white : Theme.ink)
                        }
                        .accessibilityLabel("Arrive in \(minutesText(m))")
                    }
                }
            }
            .padding(16)
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            if let e = model.error {
                Label(e, systemImage: "exclamationmark.circle.fill").font(.footnote).foregroundStyle(Theme.walkDeep)
            }

            Button {
                focus = nil
                Task { await model.findRoute() }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "figure.walk")
                    Text("Find my long way")
                }
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .frame(maxWidth: .infinity).padding(.vertical, 18)
                .background(Theme.sunset, in: Capsule()).foregroundStyle(.white)
                .shadow(color: Theme.walk.opacity(0.35), radius: 14, y: 6)
            }
            .disabled(model.to == nil)
            .opacity(model.to == nil ? 0.45 : 1)
        }
        .onAppear {
            fromText = model.useMyLocation ? "" : (model.from?.name ?? "")
            toText = model.to?.name ?? ""
        }
    }

    private var timeLeft: String {
        let m = Int(model.deadline.timeIntervalSinceNow / 60)
        return m > 0 ? "That's \(minutesText(m)) from now" : "Pick a time"
    }

    private func fieldRow<C: View>(icon: String, tint: Color, @ViewBuilder content: () -> C) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: icon == "circle.fill" ? 10 : 13, weight: .bold)).foregroundStyle(tint)
                .frame(width: 22)
            content().font(.body)
        }
        .padding(.horizontal, 14).frame(minHeight: 54)
    }
}

struct Suggestions: View {
    @ObservedObject var search: PlaceSearch
    var pick: (Place) -> Void
    var body: some View {
        VStack(spacing: 0) {
            ForEach(search.results, id: \.self) { r in
                Button {
                    Task { if let p = await search.resolve(r) { pick(p) } }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "mappin.circle.fill").foregroundStyle(Theme.faint)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(r.title).font(.subheadline).foregroundStyle(Theme.ink)
                            if !r.subtitle.isEmpty { Text(r.subtitle).font(.caption).foregroundStyle(Theme.muted).lineLimit(1) }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8).padding(.horizontal, 14)
                }
            }
        }
    }
}

/// The mark: a winding walk ending at a dot.
struct LogoMark: View {
    var body: some View {
        Canvas { ctx, s in
            ctx.fill(Path(roundedRect: CGRect(origin: .zero, size: s), cornerRadius: s.width * 0.28), with: .linearGradient(
                Gradient(colors: [Theme.sun, Theme.walk]), startPoint: .zero, endPoint: CGPoint(x: s.width, y: s.height)))
            var p = Path()
            p.move(to: .init(x: s.width * 0.18, y: s.height * 0.76))
            p.addCurve(to: .init(x: s.width * 0.5, y: s.height * 0.5), control1: .init(x: s.width * 0.4, y: s.height * 0.76), control2: .init(x: s.width * 0.28, y: s.height * 0.5))
            p.addCurve(to: .init(x: s.width * 0.72, y: s.height * 0.3), control1: .init(x: s.width * 0.72, y: s.height * 0.5), control2: .init(x: s.width * 0.6, y: s.height * 0.3))
            ctx.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: s.width * 0.1, lineCap: .round))
            ctx.fill(Path(ellipseIn: CGRect(x: s.width * 0.68, y: s.height * 0.18, width: s.width * 0.17, height: s.width * 0.17)), with: .color(.white))
        }
    }
}

// MARK: - Planning

struct PlanningView: View {
    @EnvironmentObject var model: AppModel
    private let tips = [
        "Looking for the nicest streets…",
        "Checking live Tube and bus times…",
        "Counting your extra steps…",
        "Making sure you're on time…",
    ]
    var body: some View {
        VStack(spacing: 16) {
            Fox(mood: .walking).frame(width: 130, height: 130)
            VStack(spacing: 6) {
                Text("Finding your long way").font(Theme.display(24, .bold))
                Text("The most walking that still gets you there by \(model.deadline.hm).")
                    .font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            }
            ProgressView(value: model.progress).tint(Theme.walk).scaleEffect(x: 1, y: 1.6)
                .padding(.horizontal, 30)
            Text(tips[min(tips.count - 1, Int(model.progress * Double(tips.count)))])
                .font(.footnote.weight(.semibold)).foregroundStyle(Theme.walk)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .animation(.easeInOut, value: model.progress)
    }
}

// MARK: - Result

struct ResultView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button { model.stopWalking(); model.phase = .form; model.result = nil } label: {
                    Image(systemName: "chevron.left").font(.system(size: 16, weight: .bold))
                        .frame(width: 40, height: 40).background(Theme.paper, in: Circle())
                }
                .foregroundStyle(Theme.ink)
                .accessibilityLabel("New walk")
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(model.from?.name ?? "You") → \(model.to?.name ?? "")").font(.subheadline.weight(.semibold)).lineLimit(1)
                    Text("Arrive by \(model.deadline.hm)").font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
            }

            if let r = model.result, r.tooLate {
                TooLateCard(result: r)
            } else if let plan = model.plan, let r = model.result {
                Hero(plan: plan, fastest: r.fastest)
                if r.options.count > 1 { OptionsRow(options: r.options, selected: $model.selected) }
                startButton(plan)
                if let a = model.from?.coordinate, let b = model.to?.coordinate {
                    Tile { JourneyCompare(plan: plan, fastest: r.fastest, carMinutes: Planner.carMinutes(a, b)) }
                }
                Tile {
                    VStack(alignment: .leading, spacing: 12) {
                        Eyebrow("Your route")
                        Timeline(plan: plan)
                    }
                }
                Text("Live times from TfL. Longway keeps \(Prefs.spareMinutes) minutes spare in case a bus runs late.")
                    .font(.caption).foregroundStyle(Theme.muted).padding(.horizontal, 4)
            }
        }
    }

    @ViewBuilder private func startButton(_ plan: Plan) -> some View {
        if model.phase == .live {
            Button { model.stopWalking() } label: {
                Text("End walk").font(.system(size: 17, weight: .bold, design: .rounded))
                    .frame(maxWidth: .infinity).padding(.vertical, 17)
                    .background(Theme.paper, in: Capsule()).foregroundStyle(Theme.ink)
            }
        } else {
            Button { model.startWalking() } label: {
                HStack {
                    Image(systemName: "figure.walk")
                    Text("Start walking")
                    Spacer()
                    Text(plan.leaveBy.timeIntervalSinceNow < 60 ? "Leave now" : "Leave at \(plan.leaveBy.hm)").opacity(0.9)
                }
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .padding(.horizontal, 22).padding(.vertical, 18)
                .background(Theme.sunset, in: Capsule()).foregroundStyle(.white)
                .shadow(color: Theme.walk.opacity(0.3), radius: 12, y: 5)
            }
        }
    }
}

/// A soft grey block inside the white panel.
struct Tile<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

extension ResultView {
    static func cheer(_ plan: Plan, _ fastest: Plan?) -> String {
        let extra = plan.walkMinutes - (fastest?.walkMinutes ?? 0)
        if plan.kind == .walkAll { return "All the way on foot. Lovely!" }
        if extra >= 20 { return "Ooh, \(extra) extra minutes of fresh air!" }
        if extra >= 5 { return "\(extra) bonus minutes on foot. Nice one!" }
        return "Short on time today. Every step counts!"
    }
}

struct Hero: View {
    let plan: Plan
    let fastest: Plan?
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow(plan.kind == .walkAll ? "On foot, all the way" : "On foot")
                    Text(ResultView.cheer(plan, fastest)).font(.system(size: 17, weight: .regular)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    BigNumber(value: "\(plan.walkMinutes)", unit: "min", size: 68, color: Theme.walk).padding(.top, 2)
                    Text(sentence).font(.subheadline).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Fox(mood: .cheer).frame(width: 96, height: 96).padding(.top, 6)
            }
            HStack(spacing: 8) {
                stat("\(plan.steps_.formatted())", "steps", "shoeprints.fill")
                stat("\(Health.kcal(minutes: plan.walkMinutes))", "kcal", "flame.fill")
                if let f = fastest, plan.kind != .fastest, plan.walkMinutes > f.walkMinutes {
                    stat("+\(plan.walkMinutes - f.walkMinutes) min", "vs fastest", "arrow.up.right")
                } else {
                    stat(Planner.km(plan.walkMeters), "walked", "point.topleft.down.to.point.bottomright.curvepath")
                }
            }
            .padding(.top, 16)
        }
        .padding(20)
        .background(
            LinearGradient(colors: [Theme.walkSoft, Theme.butter.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
    private func stat(_ v: String, _ l: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.walk)
            Text(v).font(Theme.display(18, .bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            Text(l).font(.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
    private var sentence: String {
        let early = plan.spareMinutes > 0 ? ", \(plan.spareMinutes) min early" : ""
        if let hop = plan.hopOnPlace, let ride = plan.hopOn {
            return "Walk to \(hop), then \(minutesText(plan.rideMinutes)) on the \(ride.title). Arrive \(plan.arrival.hm)\(early)."
        }
        return "Walk the whole way and arrive \(plan.arrival.hm)\(early)."
    }
}

struct OptionsRow: View {
    let options: [Plan]
    @Binding var selected: Int
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options.indices, id: \.self) { i in
                    let p = options[i], on = i == selected
                    Button { withAnimation(.snappy) { selected = i } } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(p.walkMinutes) min on foot").font(.subheadline.weight(.bold))
                            Text(p.hopOnPlace.map { "Hop on at \($0)" } ?? "All the way").font(.caption).lineLimit(1).opacity(0.7)
                        }
                        .foregroundStyle(on ? .white : Theme.ink)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(on ? Theme.ink : Theme.paper, in: Capsule())
                    }
                }
            }
        }
    }
}

struct Timeline: View {
    let plan: Plan
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(plan.steps.enumerated()), id: \.element.id) { i, s in
                row(time: s.start.hm, color: s.kind == .walk ? Theme.walk : s.color, dashed: s.kind == .walk, first: i == 0, last: false) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 7) {
                            if s.kind == .ride, let n = s.lineName {
                                Text(n).font(.caption.weight(.bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 7).padding(.vertical, 2)
                                    .background(s.color, in: Capsule())
                                if n != s.title { Text(s.title).font(.subheadline.weight(.semibold)) }
                            } else {
                                Text(s.title).font(.subheadline.weight(.semibold))
                            }
                        }
                        Text("\(minutesText(s.minutes)) · \(s.detail)").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
            row(time: plan.arrival.hm, color: Theme.ink, dashed: false, first: false, last: true) {
                Text("You're there!").font(.subheadline.weight(.semibold))
            }
        }
    }

    func row<C: View>(time: String, color: Color, dashed: Bool, first: Bool, last: Bool, @ViewBuilder content: () -> C) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(time).font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(Theme.muted)
                .frame(width: 42, alignment: .trailing).padding(.top, 9)
            ZStack(alignment: .top) {
                if !last {
                    if dashed {
                        DashLine().stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [0.5, 8]))
                            .frame(width: 4).padding(.top, first ? 14 : 0)
                    } else {
                        Capsule().fill(color).frame(width: 6).padding(.top, first ? 12 : 0)
                    }
                }
                Circle().fill(Theme.card).frame(width: 14, height: 14).overlay(Circle().stroke(color, lineWidth: 3)).padding(.top, 10)
            }
            .frame(width: 16)
            content().frame(maxWidth: .infinity, alignment: .leading).padding(.top, 7).padding(.bottom, last ? 2 : 16)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct DashLine: Shape {
    func path(in r: CGRect) -> Path { Path { p in p.move(to: .init(x: r.midX, y: r.minY)); p.addLine(to: .init(x: r.midX, y: r.maxY)) } }
}

struct TooLateCard: View {
    let result: PlanResult
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            FoxSays(mood: .sleepy, text: "No time for a long way today. Even the fastest route arrives late.", size: 70)
            if let f = result.fastest {
                Tile {
                    VStack(alignment: .leading, spacing: 10) {
                        Eyebrow("The quickest way")
                        Text("Gets you there at \(f.arrival.hm). Pick a later time, or go the quick way now.")
                            .font(.subheadline).foregroundStyle(Theme.muted)
                        Timeline(plan: f)
                    }
                }
            }
        }
    }
}

// MARK: - Live banner

struct LiveBanner: View {
    let live: AppModel.LiveStatus
    @EnvironmentObject var model: AppModel
    var body: some View {
        let ahead = live.aheadMinutes
        let color: Color = ahead >= 0 ? Theme.park : (ahead >= -2 ? Theme.sun : Theme.walkDeep)
        HStack(spacing: 12) {
            VStack(spacing: -2) {
                Text(ahead == 0 ? "0" : "\(ahead > 0 ? "+" : "−")\(abs(ahead))").font(Theme.display(22, .heavy)).monospacedDigit()
                Text("min").font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(.white).frame(width: 56, height: 56).background(color, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(ahead > 0 ? "Ahead. Take your time!" : ahead == 0 ? "Right on time." : "A bit behind. Pick up the pace!")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Text("\(Planner.km(live.remainingMeters)) to \(live.target) · \(live.catchText)")
                    .font(.caption).foregroundStyle(Theme.muted).lineLimit(2)
            }
            Spacer(minLength: 0)
            if ahead < -2 {
                Button("Replan") { Task { await model.replanFromHere() } }
                    .font(.subheadline.weight(.bold)).padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Theme.ink, in: Capsule()).foregroundStyle(.white)
            } else {
                Fox(mood: .walking).frame(width: 46, height: 46)
            }
        }
        .padding(10).padding(.trailing, 4)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 16, y: 6)
    }
}
