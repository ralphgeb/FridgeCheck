import SwiftUI
import MapKit

/// The Plan tab: the map, and a panel with the form or the walk.
/// On an iPhone (and the narrow Duo layouts) the panel rises over the bottom of the map; on the opened Duo held
/// sideways, map and panel stand side by side. The panel's main button is pinned to its foot, so it's always in reach.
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
                panel(bottom: 16).frame(width: Layout.panelWidth)
                    .background(Theme.card.ignoresSafeArea())
            }
        } else {
            GeometryReader { g in
                ZStack(alignment: .bottom) {
                    map(insets: EdgeInsets(top: g.safeAreaInsets.top + 12, leading: 18, bottom: panelHeight + 10, trailing: 18))
                        .ignoresSafeArea(edges: .top)
                        .overlay(alignment: .top) { banner }
                    panel(bottom: tabBarSpace + g.safeAreaInsets.bottom + (tabBarSpace > 0 ? 8 : 4))
                        .frame(maxHeight: g.size.height * (model.phase == .form ? 0.62 : 0.66) + g.safeAreaInsets.bottom)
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
        VStack(spacing: 0) {
            Capsule().fill(Theme.line).frame(width: 38, height: 5).padding(.top, 9).padding(.bottom, 12)
                .opacity(split ? 0 : 1)
            ScrollViewReader { proxy in
                ScrollView {
                    Group {
                        switch model.phase {
                        case .form: PlannerForm()
                        case .planning: PlanningView()
                        case .result, .live: ResultView()
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 12)
                    Color.clear.frame(height: 1).id("bottom")
                }
                .scrollBounceBehavior(.basedOnSize)
                .onAppear {
                    if Demo.scrollToBottom { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { proxy.scrollTo("bottom", anchor: .bottom) } }
                }
            }
            PanelFooter()
                .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, bottom)
                .background(Theme.card)
                .overlay(alignment: .top) { if model.phase != .planning { Rectangle().fill(Theme.line).frame(height: 0.5) } }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.88), value: model.phase)
    }
}

/// The one big button at the foot of the panel: find a route, start walking, or end the walk.
struct PanelFooter: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        switch model.phase {
        case .form:
            Button {
                Task { await model.findRoute() }
            } label: {
                bigLabel(icon: "figure.walk", text: "Find my walk", trailing: nil)
            }
            .disabled(model.to == nil)
            .opacity(model.to == nil ? 0.45 : 1)
        case .planning:
            EmptyView()
        case .result:
            if let plan = model.plan {
                Button { model.startWalking() } label: {
                    bigLabel(icon: "figure.walk", text: "Start walking",
                             trailing: plan.leaveBy.timeIntervalSinceNow < 60 ? "Leave now" : "Leave \(plan.leaveBy.hm)")
                }
            }
        case .live:
            Button { model.stopWalking() } label: {
                Text("End walk").font(.system(size: 17, weight: .bold, design: .rounded))
                    .frame(maxWidth: .infinity).frame(height: 56)
                    .background(Theme.paper, in: Capsule()).foregroundStyle(Theme.ink)
            }
        }
    }

    private func bigLabel(icon: String, text: String, trailing: String?) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
            Text(text)
            if let trailing { Spacer(); Text(trailing).opacity(0.9) }
        }
        .font(.system(size: 18, weight: .bold, design: .rounded))
        .frame(maxWidth: .infinity, alignment: trailing == nil ? .center : .leading)
        .padding(.horizontal, 22).frame(height: 58)
        .background(Theme.sunset, in: Capsule()).foregroundStyle(.white)
        .shadow(color: Theme.walk.opacity(0.3), radius: 12, y: 5)
    }
}

// MARK: - Form

struct PlannerForm: View {
    @EnvironmentObject var model: AppModel
    @State private var searching: SearchField?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Where to?").font(Theme.display(30, .heavy)).foregroundStyle(Theme.ink)
                Spacer()
                if WalkLog.shared.streak > 1 {
                    Label("\(WalkLog.shared.streak) days", systemImage: "flame.fill")
                        .font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.walk)
                        .padding(.horizontal, 10).padding(.vertical, 5).background(Theme.walkSoft, in: Capsule())
                }
            }

            ZStack(alignment: .trailing) {
                VStack(spacing: 0) {
                    fieldRow(icon: "circle.fill", tint: Theme.walk, text: model.useMyLocation ? "Where you are" : (model.from?.name ?? "Choose a start"),
                             placeholder: false, trailingIcon: model.useMyLocation ? "location.fill" : nil) { searching = .from }
                    Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 50).padding(.trailing, 56)
                    fieldRow(icon: "flag.fill", tint: Theme.ink, text: model.to?.name ?? "Where are you going?",
                             placeholder: model.to == nil, trailingIcon: nil) { searching = .to }
                }
                Button(action: swap) {
                    Image(systemName: "arrow.up.arrow.down").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
                        .frame(width: 38, height: 38).background(Theme.card, in: Circle())
                        .shadow(color: .black.opacity(0.06), radius: 4, y: 1)
                }
                .padding(.trailing, 12)
                .accessibilityLabel("Swap start and destination")
                .opacity(model.to == nil ? 0 : 1)
            }
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            let saved = [("Home", "house.fill"), ("Work", "briefcase.fill")].compactMap { n, i in Prefs.saved(n.lowercased()).map { (n, i, $0) } }
            if !saved.isEmpty {
                HStack(spacing: 8) {
                    ForEach(saved, id: \.0) { n, icon, place in
                        Button { model.to = place } label: {
                            Label(n, systemImage: icon).font(.system(size: 14, weight: .semibold))
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(model.to == place ? Theme.ink : Theme.paper, in: Capsule())
                                .foregroundStyle(model.to == place ? .white : Theme.ink)
                        }
                    }
                    Spacer()
                }
            }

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
        }
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-demoSearch") { searching = .to } }
        .sheet(item: $searching) { field in
            SearchSheet(field: field).environmentObject(model)
        }
    }

    private func swap() {
        guard let to = model.to else { return }
        let start = model.useMyLocation ? nil : model.from
        model.from = to
        model.useMyLocation = false
        if let start { model.to = start } else { model.to = nil; searching = .to }
    }

    private var timeLeft: String {
        let m = Int(model.deadline.timeIntervalSinceNow / 60)
        return m > 0 ? "That's \(minutesText(m)) from now" : "Pick a time"
    }

    private func fieldRow(icon: String, tint: Color, text: String, placeholder: Bool, trailingIcon: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: icon == "circle.fill" ? 10 : 13, weight: .bold)).foregroundStyle(tint)
                    .frame(width: 22)
                Text(text).font(.body).foregroundStyle(placeholder ? Theme.muted : Theme.ink).lineLimit(1)
                if let trailingIcon { Image(systemName: trailingIcon).font(.footnote).foregroundStyle(Theme.walk) }
                Spacer(minLength: 56)
            }
            .padding(.horizontal, 14).frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

enum SearchField: String, Identifiable { case from, to; var id: String { rawValue } }

/// Searching gets the whole screen: the box at the top, results under it, the keyboard below. Nothing hides.
struct SearchSheet: View {
    let field: SearchField
    var onPick: ((Place?) -> Void)? = nil          // Settings uses this to save Home/Work
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var search = PlaceSearch()
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
                    TextField(field == .from ? "Start: street, place or postcode" : "Street, place or postcode", text: $text)
                        .focused($focused).submitLabel(.search).autocorrectionDisabled()
                        .onChange(of: text) { _, v in search.query = v }
                    if !text.isEmpty {
                        Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.faint) }
                    }
                }
                .padding(.horizontal, 14).frame(height: 50)
                .background(Theme.paper, in: Capsule())
                Button("Cancel") { dismiss() }.font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 10)

            ScrollView {
                VStack(spacing: 0) {
                    if text.count < 2 {
                        if field == .from && onPick == nil {
                            row(title: "Where you are", subtitle: "Use your location", icon: "location.fill", tint: Theme.walk) {
                                model.useMyLocation = true; dismiss()
                            }
                        }
                        ForEach([("Home", "house.fill"), ("Work", "briefcase.fill")], id: \.0) { n, icon in
                            if onPick == nil, let p = Prefs.saved(n.lowercased()) {
                                row(title: n, subtitle: p.name, icon: icon, tint: Theme.ink) { pick(p) }
                            }
                        }
                        ForEach(Self.ideas, id: \.0) { name, lat, lon in
                            row(title: name, subtitle: "Popular in London", icon: "star.fill", tint: Theme.sun) {
                                pick(Place(name: name, coordinate: .init(latitude: lat, longitude: lon)))
                            }
                        }
                    }
                    ForEach(search.results, id: \.self) { r in
                        row(title: r.title, subtitle: r.subtitle, icon: "mappin", tint: Theme.muted) {
                            Task { if let p = await search.resolve(r) { pick(p) } }
                        }
                    }
                }
                .padding(.horizontal, 18)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.card.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear { focused = true }
    }

    static let ideas: [(String, Double, Double)] = [
        ("King's Cross", 51.5320, -0.1233), ("Borough Market", 51.5055, -0.0910), ("Hyde Park Corner", 51.5027, -0.1527),
        ("Shoreditch High Street", 51.5233, -0.0754), ("Covent Garden", 51.5117, -0.1240),
    ]

    private func pick(_ p: Place) {
        if let onPick { onPick(p) }
        else if field == .from { model.from = p; model.useMyLocation = false }
        else { model.to = p }
        dismiss()
    }

    private func row(title: String, subtitle: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundStyle(tint)
                    .frame(width: 38, height: 38).background(Theme.paper, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body.weight(.medium)).foregroundStyle(Theme.ink).lineLimit(1)
                    if !subtitle.isEmpty { Text(subtitle).font(.caption).foregroundStyle(Theme.muted).lineLimit(1) }
                }
                Spacer()
            }
            .padding(.vertical, 8).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
            FootTrail().frame(width: 150, height: 130)
            VStack(spacing: 6) {
                Text("Finding your walk").font(Theme.display(24, .bold))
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
                if model.choices.count > 1 {
                    VStack(alignment: .leading, spacing: 10) {
                        Eyebrow("How much do you want to walk?").padding(.top, 4)
                        RouteChoices(choices: model.choices, selected: $model.selected)
                    }
                }
                HealthRow(plan: plan, fastest: r.fastest)
                if let a = model.from?.coordinate, let b = model.to?.coordinate {
                    Tile { JourneyCompare(plan: plan, fastest: r.fastest, carMinutes: Planner.carMinutes(a, b)) }
                }
                Tile {
                    VStack(alignment: .leading, spacing: 12) {
                        Eyebrow("Step by step")
                        Timeline(plan: plan)
                    }
                }
                Text("Live times from TfL. Amble keeps \(Prefs.spareMinutes) minutes spare in case a bus runs late.")
                    .font(.caption).foregroundStyle(Theme.muted).padding(.horizontal, 4)
            }
        }
    }
}

/// Each way to make the trip as a row: how long you walk, how long you ride, when you arrive, and a bar showing the mix.
/// The quickest way is always the last row, so you can see what walking adds.
struct RouteChoices: View {
    let choices: [Plan]
    @Binding var selected: Int
    var body: some View {
        let span = max(1, choices.map { $0.arrival.timeIntervalSince(choices.map(\.leaveBy).min() ?? $0.leaveBy) }.max() ?? 1)
        let start = choices.map(\.leaveBy).min() ?? Date()
        VStack(spacing: 8) {
            ForEach(choices.indices, id: \.self) { i in
                let p = choices[i], on = i == selected
                Button { withAnimation(.snappy) { selected = i } } label: {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(title(p, i)).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                            Spacer()
                            Text("Arrive \(p.arrival.hm)").font(.system(size: 14, weight: .semibold).monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        JourneyStrip(plan: p, start: start, span: span).frame(height: 12)
                        HStack(spacing: 14) {
                            Label("\(p.walkMinutes) min walk", systemImage: "figure.walk").foregroundStyle(Theme.walkDeep)
                            if let ride = p.hopOn {
                                Label("\(p.rideMinutes) min · \(ride.lineName ?? ride.title)", systemImage: ride.title.hasPrefix("Bus") ? "bus.fill" : "tram.fill")
                                    .foregroundStyle(Theme.muted).lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .font(.system(size: 13, weight: .semibold))
                    }
                    .padding(14)
                    .background(on ? Theme.walkSoft.opacity(0.7) : Theme.paper, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(on ? Theme.walk : .clear, lineWidth: 2))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private func title(_ p: Plan, _ i: Int) -> String {
        switch p.kind {
        case .fastest: return "Quickest way"
        case .walkAll: return "Walk all the way"
        case .mixed: return i == 0 ? "Most walking" : "A bit less walking"
        }
    }
}

/// A journey as a bar on a shared clock: walking in warm orange, rides in their line colour, waits left empty.
struct JourneyStrip: View {
    let plan: Plan
    let start: Date
    let span: TimeInterval
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.ink.opacity(0.05))
                ForEach(plan.steps) { s in
                    let x = CGFloat(s.start.timeIntervalSince(start) / span) * g.size.width
                    let w = max(6, CGFloat(s.end.timeIntervalSince(s.start) / span) * g.size.width - 2)
                    Capsule().fill(s.kind == .walk ? AnyShapeStyle(Theme.sunset) : AnyShapeStyle(s.color))
                        .frame(width: w).offset(x: x)
                }
            }
        }
        .accessibilityHidden(true)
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
        if plan.kind == .fastest { return "The quickest way, for when you're in a hurry." }
        if plan.kind == .walkAll { return "All the way on foot. Lovely!" }
        if extra >= 20 { return "\(extra) extra minutes of fresh air." }
        if extra >= 5 { return "\(extra) bonus minutes on foot. Nice one!" }
        return "Short on time today. Every step counts!"
    }
}

struct Hero: View {
    let plan: Plan
    let fastest: Plan?
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                BigNumber(value: "\(plan.walkMinutes)", unit: "min", size: 58, color: Theme.walk)
                Text("on foot").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.walkDeep)
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("Arrive").font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
                    Text(plan.arrival.hm).font(Theme.display(24, .heavy)).monospacedDigit()
                }
            }
            Text(ResultView.cheer(plan, fastest)).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.ink)
            Text(sentence).font(.subheadline).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(
            LinearGradient(colors: [Theme.walkSoft, Theme.butter.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
    private var sentence: String {
        let early = plan.spareMinutes > 0 ? ", \(plan.spareMinutes) min early" : ""
        if let hop = plan.hopOnPlace, let ride = plan.hopOn {
            return "Walk to \(hop), then \(minutesText(plan.rideMinutes)) on the \(ride.title). Leave \(plan.leaveBy.hm)\(early)."
        }
        return "Leave \(plan.leaveBy.hm) and walk the whole way\(early)."
    }
}

/// Steps, calories and what walking adds, for the chosen way.
struct HealthRow: View {
    let plan: Plan
    let fastest: Plan?
    var body: some View {
        HStack(spacing: 8) {
            stat("\(plan.steps_.formatted())", "steps", "shoeprints.fill")
            stat("\(Health.kcal(minutes: plan.walkMinutes))", "kcal", "flame.fill")
            if let f = fastest, plan.kind != .fastest, plan.walkMinutes > f.walkMinutes {
                stat("+\(plan.walkMinutes - f.walkMinutes) min", "vs quickest", "arrow.up.right")
            } else {
                stat(Planner.km(plan.walkMeters), "walked", "point.topleft.down.to.point.bottomright.curvepath")
            }
        }
    }
    private func stat(_ v: String, _ l: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.walk)
            Text(v).font(Theme.display(18, .bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            Text(l).font(.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
            Says(mood: .sleepy, text: "No time for a long way today. Even the fastest route arrives late.", size: 70)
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
                Walker(mood: .walking).frame(width: 46, height: 46)
            }
        }
        .padding(10).padding(.trailing, 4)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 16, y: 6)
    }
}
