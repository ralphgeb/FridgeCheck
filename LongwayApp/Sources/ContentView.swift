import SwiftUI
import MapKit

struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @State private var sheetHeight: CGFloat = 420

    var body: some View {
        ZStack(alignment: .bottom) {
            RouteMap(plan: model.plan, from: model.useMyLocation && model.phase == .form ? nil : model.from, to: model.to,
                     me: model.location.location?.coordinate, bottomInset: sheetHeight)

            if model.phase == .live, let live = model.live {
                LiveBanner(live: live)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.horizontal, 14)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            VStack(spacing: 0) {
                Capsule().fill(Theme.line).frame(width: 40, height: 5).padding(.top, 8).padding(.bottom, 6)
                ScrollView {
                    Group {
                        switch model.phase {
                        case .form: PlannerForm()
                        case .planning: PlanningView()
                        case .result, .live: ResultView()
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 24)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .frame(maxHeight: model.phase == .form || model.phase == .planning ? 470 : 560)
            .fixedSize(horizontal: false, vertical: model.phase == .planning)
            .background(Theme.bg)
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26))
            .shadow(color: .black.opacity(0.14), radius: 24, y: -4)
            .background(GeometryReader { g in Color.clear.onAppear { sheetHeight = g.size.height }.onChange(of: g.size.height) { _, h in sheetHeight = h } })
        }
        .ignoresSafeArea(.container, edges: .bottom)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: model.phase)
        .preferredColorScheme(.light)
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
        VStack(alignment: .leading, spacing: 12) {
            Brand()

            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Circle().fill(Theme.walk).frame(width: 10, height: 10)
                    if model.useMyLocation && focus != .from {
                        Button { model.useMyLocation = false; focus = .from } label: {
                            HStack { Image(systemName: "location.fill").font(.footnote); Text("Your location") }
                                .foregroundStyle(Theme.walk).font(.body.weight(.semibold))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(height: 48)
                    } else {
                        TextField("From: address or place", text: $fromText)
                            .focused($focus, equals: .from).frame(height: 48)
                            .onChange(of: fromText) { _, v in fromSearch.query = v }
                        Button { model.useMyLocation = true; fromText = ""; focus = nil } label: {
                            Image(systemName: "location").foregroundStyle(Theme.muted)
                        }
                        .accessibilityLabel("Use my location")
                    }
                }
                if focus == .from { Suggestions(search: fromSearch) { p in model.from = p; fromText = p.name; focus = .to } }
                Divider().padding(.leading, 22)
                HStack(spacing: 12) {
                    Circle().fill(Theme.accent).frame(width: 10, height: 10)
                    TextField("To: e.g. King's Cross", text: $toText)
                        .focused($focus, equals: .to).frame(height: 48)
                        .onChange(of: toText) { _, v in toSearch.query = v }
                }
                if focus == .to { Suggestions(search: toSearch) { p in model.to = p; toText = p.name; focus = nil } }
            }
            .padding(.horizontal, 14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line))

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Arrive by").font(.body.weight(.semibold))
                    Spacer()
                    DatePicker("", selection: $model.deadline, in: Date()..., displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Text("or in").font(.footnote).foregroundStyle(Theme.muted)
                        ForEach([30, 45, 60, 90], id: \.self) { m in
                            Button(minutesText(m)) { model.deadline = AppModel.roundedNow(plus: m) }
                                .font(.footnote.weight(.semibold))
                                .padding(.horizontal, 11).padding(.vertical, 6)
                                .background(Theme.bg, in: Capsule())
                                .foregroundStyle(Theme.ink)
                        }
                    }
                }
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line))

            if let e = model.error {
                Label(e, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote).foregroundStyle(Color(red: 0.7, green: 0.2, blue: 0.1))
            }

            Button {
                focus = nil
                Task { await model.findRoute() }
            } label: {
                Text("Find my long way").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(Theme.walk, in: RoundedRectangle(cornerRadius: 16)).foregroundStyle(.white)
                    .shadow(color: Theme.walk.opacity(0.3), radius: 10, y: 5)
            }
            .disabled(model.to == nil)
            .opacity(model.to == nil ? 0.55 : 1)
        }
        .onAppear {
            fromText = model.useMyLocation ? "" : (model.from?.name ?? "")
            toText = model.to?.name ?? ""
        }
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
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8).padding(.leading, 22)
                }
                Divider().padding(.leading, 22)
            }
        }
    }
}

struct Brand: View {
    var body: some View {
        HStack(spacing: 12) {
            LogoMark().frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 1) {
                Text("Longway").font(.system(.title2, design: .rounded).weight(.bold))
                Text("Walk the slow way. Still arrive on time.").font(.footnote).foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .foregroundStyle(Theme.ink)
    }
}

struct LogoMark: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12).fill(Theme.walk)
            .overlay(
                Canvas { ctx, s in
                    var p = Path()
                    p.move(to: .init(x: s.width * 0.16, y: s.height * 0.74))
                    p.addCurve(to: .init(x: s.width * 0.5, y: s.height * 0.5), control1: .init(x: s.width * 0.3, y: s.height * 0.74), control2: .init(x: s.width * 0.34, y: s.height * 0.5))
                    p.addCurve(to: .init(x: s.width * 0.82, y: s.height * 0.28), control1: .init(x: s.width * 0.66, y: s.height * 0.5), control2: .init(x: s.width * 0.7, y: s.height * 0.28))
                    ctx.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: s.width * 0.09, lineCap: .round, dash: [s.width * 0.001, s.width * 0.16]))
                    ctx.fill(Path(ellipseIn: CGRect(x: s.width * 0.73, y: s.height * 0.19, width: s.width * 0.18, height: s.width * 0.18)), with: .color(.white))
                }
            )
    }
}

// MARK: - Planning

struct PlanningView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Finding the longest walk that still gets you there by \(model.deadline.hm)…")
                .font(.headline).foregroundStyle(Theme.ink)
            ProgressView(value: model.progress).tint(Theme.walk)
            Text("Checking live Tube, bus and train times along the way.").font(.footnote).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 18)
    }
}

// MARK: - Result

struct ResultView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { model.stopWalking(); model.phase = .form; model.result = nil } label: {
                    Label("New route", systemImage: "chevron.left").font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(Theme.muted)
                Spacer()
                Text("Arrive by \(model.deadline.hm)").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.muted)
            }
            .padding(.top, 2)

            if let r = model.result, r.tooLate {
                TooLateCard(result: r)
            } else if let plan = model.plan, let r = model.result {
                Hero(plan: plan)
                if r.options.count > 1 { OptionsRow(options: r.options, selected: $model.selected) }
                if let f = r.fastest, plan.kind != .fastest { CompareCard(plan: plan, fastest: f) }
                Timeline(plan: plan)
                if model.phase == .live {
                    Button { model.stopWalking() } label: {
                        Text("Stop").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 15)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16)).foregroundStyle(Theme.ink)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
                    }
                } else {
                    Button { model.startWalking() } label: {
                        Label("Start walking", systemImage: "figure.walk").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                            .background(Theme.walk, in: RoundedRectangle(cornerRadius: 16)).foregroundStyle(.white)
                    }
                }
                Text("Times from TfL. Longway keeps \(2) minutes spare so a late bus doesn't make you late.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }
}

struct Hero: View {
    let plan: Plan
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(plan.kind == .walkAll ? "WALK ALL THE WAY" : "YOU'LL WALK").font(.caption.weight(.bold)).tracking(1).opacity(0.85)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(plan.walkMinutes)").font(.system(size: 52, weight: .heavy, design: .rounded))
                Text("min").font(.title3.weight(.bold)).opacity(0.9)
                Spacer()
            }
            Text(subtitle).font(.subheadline).opacity(0.95)
            HStack(spacing: 8) {
                Stat(value: Planner.km(plan.walkMeters), label: "walked")
                Stat(value: plan.steps_.formatted(), label: "steps")
                Stat(value: plan.arrival.hm, label: plan.spareMinutes > 0 ? "\(plan.spareMinutes) min early" : "on time")
            }
            .padding(.top, 10)
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(
            ZStack(alignment: .topTrailing) {
                Theme.walk
                Circle().fill(.white.opacity(0.08)).frame(width: 170).offset(x: 50, y: -60)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }
    var subtitle: String {
        let leave = plan.leaveBy.timeIntervalSinceNow < 60 ? "Leave now" : "Leave by \(plan.leaveBy.hm)"
        if let hop = plan.hopOnPlace, let ride = plan.hopOn {
            return "\(leave), walk to \(hop), then \(minutesText(plan.rideMinutes)) on the \(ride.lineName ?? "train")"
        }
        return "\(leave) and walk the whole way"
    }
}

struct Stat: View {
    let value: String, label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value).font(.headline.monospacedDigit())
            Text(label).font(.caption2).opacity(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct OptionsRow: View {
    let options: [Plan]
    @Binding var selected: Int
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options.indices, id: \.self) { i in
                    let p = options[i]
                    Button { withAnimation { selected = i } } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Walk \(minutesText(p.walkMinutes))").font(.subheadline.weight(.bold))
                            Text(p.hopOnPlace.map { "Hop on at \($0)" } ?? "All the way").font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                        }
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .background(i == selected ? Theme.walkSoft : Theme.card, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(i == selected ? Theme.walk : Theme.line, lineWidth: i == selected ? 2 : 1))
                    }
                }
            }
        }
    }
}

struct CompareCard: View {
    let plan: Plan, fastest: Plan
    var body: some View {
        let extra = plan.walkMinutes - fastest.walkMinutes
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                bar(minutes: fastest.walkMinutes, color: Theme.muted.opacity(0.5))
                bar(minutes: plan.walkMinutes, color: Theme.walk)
            }
            .frame(width: 80)
            Text(extra > 0
                 ? "**\(extra) min more walking** than the fastest route, which only walks \(minutesText(fastest.walkMinutes))."
                 : "The fastest route already walks the most.")
                .font(.footnote).foregroundStyle(Theme.muted)
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
    }
    func bar(minutes: Int, color: Color) -> some View {
        let maxM = Double(max(plan.walkMinutes, fastest.walkMinutes, 1))
        return GeometryReader { g in
            Capsule().fill(color).frame(width: max(6, g.size.width * Double(minutes) / maxM))
        }
        .frame(height: 8)
    }
}

struct Timeline: View {
    let plan: Plan
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(plan.steps.enumerated()), id: \.element.id) { i, s in
                row(time: s.start.hm, color: s.color, dashed: s.kind == .walk, first: i == 0, last: false) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            if s.kind == .ride, let n = s.lineName {
                                Text(n).font(.caption.weight(.bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 6).padding(.vertical, 1)
                                    .background(s.color, in: RoundedRectangle(cornerRadius: 5))
                            } else {
                                Image(systemName: "figure.walk").font(.footnote.weight(.bold)).foregroundStyle(Theme.walk)
                            }
                            Text(s.kind == .walk ? s.title : s.title).font(.subheadline.weight(.semibold))
                        }
                        Text("\(minutesText(s.minutes)) · \(s.detail)").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
            row(time: plan.arrival.hm, color: Theme.accent, dashed: false, first: false, last: true) {
                Text("Arrive").font(.subheadline.weight(.semibold))
            }
        }
        .padding(.vertical, 6)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line))
    }

    func row<C: View>(time: String, color: Color, dashed: Bool, first: Bool, last: Bool, @ViewBuilder content: () -> C) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(time).font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(last ? Theme.accent : Theme.muted)
                .frame(width: 42, alignment: .trailing).padding(.top, 11)
            ZStack(alignment: .top) {
                if !last {
                    Rectangle()
                        .fill(dashed ? Color.clear : color)
                        .overlay(dashed ? AnyView(DashedLine().stroke(Theme.walk, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [0.1, 9]))) : AnyView(EmptyView()))
                        .frame(width: dashed ? 4 : 6)
                        .padding(.top, first ? 14 : 0)
                } else {
                    Rectangle().fill(Color.clear).frame(width: 6, height: 14)
                }
                Circle().fill(.white).frame(width: 14, height: 14).overlay(Circle().stroke(color, lineWidth: 3)).padding(.top, 12)
            }
            .frame(width: 18)
            content().frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 9)
        }
        .padding(.horizontal, 12)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct DashedLine: Shape {
    func path(in r: CGRect) -> Path { Path { p in p.move(to: .init(x: r.midX, y: r.minY)); p.addLine(to: .init(x: r.midX, y: r.maxY)) } }
}

struct TooLateCard: View {
    let result: PlanResult
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Even the fastest way won't make it").font(.headline)
            if let f = result.fastest {
                Text("The quickest route gets you there at \(f.arrival.hm). Pick a later time, or go now.")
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
        let color: Color = ahead >= 0 ? Theme.walk : (ahead >= -2 ? Color.orange : Color(red: 0.85, green: 0.2, blue: 0.15))
        HStack(spacing: 12) {
            Image(systemName: ahead >= 0 ? "figure.walk" : "hare.fill").font(.title2).foregroundStyle(.white)
                .frame(width: 48, height: 48).background(color, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(ahead > 0 ? "\(ahead) min ahead. Take your time" : ahead == 0 ? "Right on time" : "\(-ahead) min behind. Speed up")
                    .font(.headline)
                Text("\(Planner.km(live.remainingMeters)) to \(live.target) · \(live.catchText)")
                    .font(.caption).foregroundStyle(Theme.muted).lineLimit(2)
            }
            Spacer(minLength: 0)
            if ahead < -2 {
                Button("Replan") { Task { await model.replanFromHere() } }
                    .font(.subheadline.weight(.bold)).padding(.horizontal, 12).padding(.vertical, 8)
                    .background(color, in: Capsule()).foregroundStyle(.white)
            }
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
        .padding(.top, 8)
    }
}
