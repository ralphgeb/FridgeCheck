import SwiftUI
import MapKit

/// The Plan tab: the map, and a panel with the form or the walk.
/// On an iPhone (and the narrow Duo layouts) the panel sits over the bottom of the map; on the opened Duo held
/// sideways, map and panel stand side by side.
struct PlanScreen: View {
    @EnvironmentObject var model: AppModel
    var split: Bool
    var rail: Bool
    @State private var panelHeight: CGFloat = 380

    var body: some View {
        if split {
            HStack(spacing: 0) {
                map(insets: EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    .overlay(alignment: .top) { banner }
                panel.frame(width: Layout.panelWidth)
                    .background(Theme.card.ignoresSafeArea())
                    .overlay(alignment: .leading) { Rectangle().fill(Theme.line).frame(width: 0.5).ignoresSafeArea() }
            }
        } else {
            GeometryReader { g in
                ZStack(alignment: .bottom) {
                    map(insets: EdgeInsets(top: g.safeAreaInsets.top + 10, leading: 16, bottom: panelHeight + 8, trailing: 16))
                        .ignoresSafeArea(edges: .top)
                        .overlay(alignment: .top) { banner }
                    panel
                        .frame(maxHeight: g.size.height * (model.phase == .form ? 0.62 : 0.66))
                        .fixedSize(horizontal: false, vertical: true)
                        .background(Theme.card)
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24))
                        .overlay(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24).strokeBorder(Theme.line, lineWidth: 0.5))
                        .shadow(color: .black.opacity(0.06), radius: 18, y: -2)
                        .background(GeometryReader { p in Color.clear.onAppear { panelHeight = p.size.height }.onChange(of: p.size.height) { _, h in panelHeight = h } })
                }
            }
        }
    }

    private func map(insets: EdgeInsets) -> some View {
        RouteMap(plan: model.plan, from: model.useMyLocation && model.phase == .form ? nil : model.from, to: model.to,
                 me: model.location.location?.coordinate, insets: insets, showMe: model.location.authorized)
    }

    @ViewBuilder private var banner: some View {
        if model.phase == .live, let live = model.live {
            LiveBanner(live: live).padding(.horizontal, 12).padding(.top, 6)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private var panel: some View {
        ScrollView {
            Group {
                switch model.phase {
                case .form: PlannerForm()
                case .planning: PlanningView()
                case .result, .live: ResultView()
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .animation(.spring(response: 0.4, dampingFraction: 0.9), value: model.phase)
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
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                LogoMark().frame(width: 30, height: 30)
                Text("Longway").font(Theme.serif(22))
                Spacer()
                if WalkLog.shared.streak > 1 {
                    Label("\(WalkLog.shared.streak)-day streak", systemImage: "flame.fill")
                        .font(.caption.weight(.bold)).foregroundStyle(Theme.walk)
                        .padding(.horizontal, 10).padding(.vertical, 5).background(Theme.walkSoft, in: Capsule())
                }
            }
            HStack(alignment: .bottom, spacing: 4) {
                Text("Take the long way.\nStill arrive on time.")
                    .font(Theme.serif(27, .semibold)).foregroundStyle(Theme.ink).lineSpacing(1)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Fox(mood: .happy).frame(width: 74, height: 74).padding(.bottom, -6)
            }

            VStack(spacing: 0) {
                fieldRow(label: "From", dot: Theme.walk) {
                    if model.useMyLocation && focus != .from {
                        Button { model.useMyLocation = false; focus = .from } label: {
                            Label("Where you are", systemImage: "location.fill").font(.body.weight(.semibold)).foregroundStyle(Theme.walk)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        HStack {
                            TextField("Street, place or postcode", text: $fromText).focused($focus, equals: .from)
                                .onChange(of: fromText) { _, v in fromSearch.query = v }
                            Button { model.useMyLocation = true; fromText = ""; focus = nil } label: {
                                Image(systemName: "location").foregroundStyle(Theme.muted)
                            }
                            .accessibilityLabel("Start from where you are")
                        }
                    }
                }
                if focus == .from { Suggestions(search: fromSearch) { p in model.from = p; fromText = p.name; focus = .to } }
                Rectangle().fill(Theme.line).frame(height: 0.5)
                fieldRow(label: "To", dot: Theme.ink) {
                    TextField("Where are you going?", text: $toText).focused($focus, equals: .to)
                        .onChange(of: toText) { _, v in toSearch.query = v }
                }
                if focus == .to { Suggestions(search: toSearch) { p in model.to = p; toText = p.name; focus = nil } }
                Rectangle().fill(Theme.line).frame(height: 0.5)
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Eyebrow("Arrive by")
                        DatePicker("", selection: $model.deadline, in: Date()..., displayedComponents: .hourAndMinute)
                            .labelsHidden().tint(Theme.walk)
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        ForEach([30, 45, 60, 90], id: \.self) { m in
                            Button { model.deadline = AppModel.roundedNow(plus: m) } label: {
                                Text(m < 60 ? "\(m)′" : m == 60 ? "1h" : "1½h")
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(minWidth: 36).padding(.vertical, 7)
                                    .background(Theme.paper, in: Capsule())
                                    .foregroundStyle(Theme.ink)
                            }
                            .accessibilityLabel("Arrive in \(minutesText(m))")
                        }
                    }
                }
                .padding(.vertical, 12)
            }

            if let e = model.error {
                Label(e, systemImage: "exclamationmark.circle").font(.footnote).foregroundStyle(Theme.walkDeep)
            }

            Button {
                focus = nil
                Task { await model.findRoute() }
            } label: {
                HStack {
                    Text("Find the long way").font(.headline)
                    Spacer()
                    Image(systemName: "arrow.right").font(.headline)
                }
                .padding(.horizontal, 22).padding(.vertical, 17)
                .background(Theme.ink, in: Capsule()).foregroundStyle(Theme.card)
            }
            .disabled(model.to == nil)
            .opacity(model.to == nil ? 0.4 : 1)
        }
        .onAppear {
            fromText = model.useMyLocation ? "" : (model.from?.name ?? "")
            toText = model.to?.name ?? ""
        }
    }

    private func fieldRow<C: View>(label: String, dot: Color, @ViewBuilder content: () -> C) -> some View {
        HStack(spacing: 14) {
            Circle().fill(dot).frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 3) {
                Eyebrow(label)
                content().font(.body)
            }
        }
        .padding(.vertical, 11)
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
                    VStack(alignment: .leading, spacing: 1) {
                        Text(r.title).font(.subheadline).foregroundStyle(Theme.ink)
                        if !r.subtitle.isEmpty { Text(r.subtitle).font(.caption).foregroundStyle(Theme.muted).lineLimit(1) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8).padding(.leading, 23)
                }
            }
        }
    }
}

/// The mark: a winding walk ending at a dot.
struct LogoMark: View {
    var body: some View {
        Canvas { ctx, s in
            ctx.fill(Path(roundedRect: CGRect(origin: .zero, size: s), cornerRadius: s.width * 0.28), with: .color(Theme.walk))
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
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Spacer(); Fox(mood: .walking).frame(width: 110, height: 110); Spacer() }
            Eyebrow("Finding your long way", color: Theme.walk)
            Text("The longest walk that still gets you there by \(model.deadline.hm).")
                .font(Theme.serif(22, .semibold)).fixedSize(horizontal: false, vertical: true)
            ProgressView(value: model.progress).tint(Theme.walk)
            Text("Checking live Tube, bus and train times along the way.").font(.footnote).foregroundStyle(Theme.muted)
        }
        .padding(.bottom, 8)
    }
}

// MARK: - Result

struct ResultView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Button { model.stopWalking(); model.phase = .form; model.result = nil } label: {
                    Label("New walk", systemImage: "chevron.left").font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(Theme.muted)
                Spacer()
                Eyebrow("Arrive by \(model.deadline.hm)")
            }

            if let r = model.result, r.tooLate {
                TooLateCard(result: r)
            } else if let plan = model.plan, let r = model.result {
                Hero(plan: plan, fastest: r.fastest)
                FoxSays(mood: .cheer, text: cheer(plan, r.fastest))
                if r.options.count > 1 { OptionsRow(options: r.options, selected: $model.selected) }
                if let a = model.from?.coordinate, let b = model.to?.coordinate {
                    JourneyCompare(plan: plan, fastest: r.fastest, carMinutes: Planner.carMinutes(a, b))
                        .padding(16).background(Theme.paper, in: RoundedRectangle(cornerRadius: 20))
                }
                Eyebrow("Your route")
                Timeline(plan: plan)
                if model.phase == .live {
                    Button { model.stopWalking() } label: {
                        Text("End walk").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                            .overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 1.2)).foregroundStyle(Theme.ink)
                    }
                } else {
                    Button { model.startWalking() } label: {
                        HStack {
                            Image(systemName: "figure.walk")
                            Text("Start walking")
                            Spacer()
                            Text("Leave \(plan.leaveBy.timeIntervalSinceNow < 60 ? "now" : "at \(plan.leaveBy.hm)")").opacity(0.85)
                        }
                        .font(.headline)
                        .padding(.horizontal, 22).padding(.vertical, 17)
                        .background(Theme.walk, in: Capsule()).foregroundStyle(.white)
                    }
                }
                Text("Live times from TfL. Longway keeps \(Prefs.spareMinutes) minutes spare in case a bus runs late.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }
}

extension ResultView {
    func cheer(_ plan: Plan, _ fastest: Plan?) -> String {
        let extra = plan.walkMinutes - (fastest?.walkMinutes ?? 0)
        let kcal = Health.kcal(minutes: plan.walkMinutes)
        if plan.kind == .walkAll { return "All the way on foot! That's about \(kcal) kcal and a lot of fresh air." }
        if extra >= 5 { return "\(extra) extra minutes of walking, about \(kcal) kcal. Nice one!" }
        return "Not much time today, but every step counts."
    }
}

struct Hero: View {
    let plan: Plan
    let fastest: Plan?
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow(plan.kind == .walkAll ? "On foot, all the way" : "On foot", color: Theme.walk)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(plan.walkMinutes)").font(Theme.serif(76, .bold)).foregroundStyle(Theme.walk)
                Text("minutes").font(Theme.serif(22, .semibold)).foregroundStyle(Theme.walk)
            }
            .padding(.top, -6)
            Text(sentence).font(Theme.serif(18, .regular)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 0) {
                stat(plan.steps_.formatted(), "Steps")
                divider
                stat("\(Health.kcal(minutes: plan.walkMinutes))", "kcal")
                divider
                if let f = fastest, plan.kind != .fastest, plan.walkMinutes > f.walkMinutes {
                    stat("+\(plan.walkMinutes - f.walkMinutes)′", "vs fastest")
                } else {
                    stat(plan.arrival.hm, "Arrive")
                }
            }
            .padding(.vertical, 12)
            .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 0.5) }
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 0.5) }
            .padding(.top, 4)
        }
    }
    private var divider: some View { Rectangle().fill(Theme.line).frame(width: 0.5, height: 34) }
    private func stat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(v).font(Theme.serif(20, .semibold)).monospacedDigit()
            Eyebrow(l)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 12)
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
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow("Other ways")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options.indices, id: \.self) { i in
                        let p = options[i], on = i == selected
                        Button { withAnimation { selected = i } } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(p.walkMinutes) min on foot").font(.subheadline.weight(.bold))
                                Text(p.hopOnPlace.map { "Hop on at \($0)" } ?? "All the way").font(.caption).lineLimit(1).opacity(0.75)
                            }
                            .foregroundStyle(on ? .white : Theme.ink)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(on ? Theme.ink : Theme.paper, in: RoundedRectangle(cornerRadius: 14))
                        }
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
                row(time: s.start.hm, color: s.kind == .walk ? Theme.walk : s.color, thick: s.kind == .ride, first: i == 0, last: false) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 7) {
                            if s.kind == .ride, let n = s.lineName {
                                Text(n).font(.caption.weight(.bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(s.color, in: RoundedRectangle(cornerRadius: 4))
                            }
                            Text(s.kind == .walk ? s.title : (s.lineName == s.title ? "" : s.title))
                                .font(.subheadline.weight(.semibold))
                        }
                        Text("\(minutesText(s.minutes)) · \(s.detail)").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
            row(time: plan.arrival.hm, color: Theme.ink, thick: false, first: false, last: true) {
                Text("Arrive").font(.subheadline.weight(.semibold))
            }
        }
    }

    func row<C: View>(time: String, color: Color, thick: Bool, first: Bool, last: Bool, @ViewBuilder content: () -> C) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(time).font(.system(size: 13, weight: .semibold).monospacedDigit()).foregroundStyle(Theme.muted)
                .frame(width: 42, alignment: .trailing).padding(.top, 9)
            ZStack(alignment: .top) {
                if !last {
                    Rectangle().fill(color).frame(width: thick ? 5 : 3).padding(.top, first ? 12 : 0)
                }
                Circle().fill(Theme.card).frame(width: 13, height: 13).overlay(Circle().stroke(color, lineWidth: 2.5)).padding(.top, 10)
            }
            .frame(width: 16)
            content().frame(maxWidth: .infinity, alignment: .leading).padding(.top, 7).padding(.bottom, last ? 4 : 16)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct TooLateCard: View {
    let result: PlanResult
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("No time for a long way", color: Theme.walkDeep)
            Text("Even the fastest route arrives after \(result.options.first?.deadline.hm ?? "then").")
                .font(Theme.serif(20, .semibold)).fixedSize(horizontal: false, vertical: true)
            if let f = result.fastest {
                Text("It gets you there at \(f.arrival.hm). Pick a later time, or go the quick way now.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
                Timeline(plan: f)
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
        let color: Color = ahead >= 0 ? Theme.park : (ahead >= -2 ? Color(hex: 0xD98A1A) : Theme.walkDeep)
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(ahead == 0 ? "0" : "\(ahead > 0 ? "+" : "−")\(abs(ahead))").font(Theme.serif(22, .bold)).monospacedDigit()
                Text("min").font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(.white).frame(width: 54, height: 54).background(color, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(ahead > 0 ? "Ahead. Take your time." : ahead == 0 ? "Right on time." : "Behind. Pick up the pace.")
                    .font(.headline)
                Text("\(Planner.km(live.remainingMeters)) to \(live.target) · \(live.catchText)")
                    .font(.caption).foregroundStyle(Theme.muted).lineLimit(2)
            }
            Spacer(minLength: 0)
            if ahead < -2 {
                Button("Replan") { Task { await model.replanFromHere() } }
                    .font(.subheadline.weight(.bold)).padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Theme.ink, in: Capsule()).foregroundStyle(.white)
            }
        }
        .padding(10).padding(.trailing, 4)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.line, lineWidth: 0.5))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 4)
    }
}
