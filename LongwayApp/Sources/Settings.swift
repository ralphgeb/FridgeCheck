import SwiftUI

/// Everything you can change, grouped in cards.
struct SettingsView: View {
    var wide: Bool
    @EnvironmentObject var model: AppModel
    @Environment(\.tabBarSpace) private var tabBarSpace
    @AppStorage(Prefs.paceKey) private var pace = Prefs.Pace.average.rawValue
    @AppStorage(Prefs.spareKey) private var spare = 3
    @AppStorage(Prefs.busKey) private var buses = true
    @AppStorage(Prefs.goalKey) private var goal = 10_000
    @AppStorage(Prefs.milesKey) private var miles = false
    @AppStorage(Prefs.introKey) private var seenIntro = false
    @State private var editing: String?
    @State private var confirmClear = false
    @State private var placesVersion = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Settings").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.muted)
                    Text("Make it yours").font(Theme.display(34, .heavy))
                }
                .padding(.top, 12).padding(.horizontal, 4)

                section("Your walking") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Pace").font(.body.weight(.semibold))
                            Spacer()
                            Text(Prefs.Pace(rawValue: pace)?.note ?? "").font(.subheadline).foregroundStyle(Theme.muted)
                        }
                        Picker("Pace", selection: $pace) {
                            ForEach(Prefs.Pace.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                        .pickerStyle(.segmented)
                    }
                    divider
                    Stepper(value: $goal, in: 2_000...30_000, step: 1_000) {
                        HStack {
                            Text("Daily step goal").font(.body.weight(.semibold))
                            Spacer()
                            Text(goal.formatted()).font(Theme.display(17, .bold)).monospacedDigit().foregroundStyle(Theme.walk)
                        }
                    }
                    divider
                    Toggle(isOn: $miles) { Text("Show miles").font(.body.weight(.semibold)) }.tint(Theme.walk)
                }

                section("Journeys") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Minutes to spare").font(.body.weight(.semibold))
                        Text("Arrive this early, in case a train or bus runs late.").font(.subheadline).foregroundStyle(Theme.muted)
                        Picker("Minutes to spare", selection: $spare) {
                            ForEach([0, 2, 3, 5, 10], id: \.self) { Text("\($0) min").tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    divider
                    Toggle(isOn: $buses) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Use buses").font(.body.weight(.semibold))
                            Text("Otherwise trains, Tube and trams only").font(.subheadline).foregroundStyle(Theme.muted)
                        }
                    }
                    .tint(Theme.walk)
                }

                section("Places") {
                    placeRow("Home", icon: "house.fill", key: "home")
                    divider
                    placeRow("Work", icon: "briefcase.fill", key: "work")
                }
                .id(placesVersion)

                section("Your data") {
                    Button { seenIntro = false } label: { rowLabel("Show the welcome again", icon: "sparkles") }
                    divider
                    Button(role: .destructive) { confirmClear = true } label: { rowLabel("Clear my walks", icon: "trash", tint: Theme.walkDeep) }
                    Text("Your walks stay on this iPhone. Amble has no account and sends nothing about you anywhere.")
                        .font(.caption).foregroundStyle(Theme.muted).padding(.top, 6)
                }

                section("About") {
                    HStack(spacing: 12) {
                        LogoMark().frame(width: 40, height: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Amble").font(Theme.display(20, .bold))
                            Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    Text("Finds the way that walks the most and still gets you there on time. Works wherever there are public timetables. Journeys and walking routes from Transitous (open data); maps by Google.")
                        .font(.footnote).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true).padding(.top, 8)
                }
                Color.clear.frame(height: tabBarSpace)
            }
            .padding(.horizontal, 18)
            .frame(maxWidth: wide ? 640 : .infinity)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper.ignoresSafeArea())
        .sheet(item: Binding(get: { editing.map { Editing(key: $0) } }, set: { editing = $0?.key })) { e in
            SearchSheet(field: .to, onPick: { p in Prefs.save(p, as: e.key); placesVersion += 1 }).environmentObject(model)
        }
        .confirmationDialog("Clear all your walks?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Clear walks", role: .destructive) { WalkLog.shared.clear() }
        } message: { Text("Your bonus distance and streak start again from zero.") }
    }

    private struct Editing: Identifiable { let key: String; var id: String { key } }

    private var divider: some View { Rectangle().fill(Theme.line).frame(height: 1).padding(.vertical, 12) }

    private func section<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(title).padding(.horizontal, 6)
            Card(padding: 18) { content() }
        }
    }

    private func rowLabel(_ text: String, icon: String, tint: Color = Theme.ink) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).frame(width: 22)
            Text(text).font(.body.weight(.semibold))
            Spacer()
        }
        .foregroundStyle(tint).contentShape(Rectangle())
    }

    private func placeRow(_ name: String, icon: String, key: String) -> some View {
        let p = Prefs.saved(key)
        return HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.walk)
                .frame(width: 36, height: 36).background(Theme.walkSoft, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.body.weight(.semibold))
                Text(p?.name ?? "Not set").font(.subheadline).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer()
            if p != nil {
                Button { Prefs.save(nil, as: key); placesVersion += 1 } label: {
                    Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.muted)
                        .frame(width: 30, height: 30).background(Theme.paper, in: Circle())
                }
                .accessibilityLabel("Remove \(name)")
            }
            Button(p == nil ? "Set" : "Change") { editing = key }
                .font(.subheadline.weight(.bold)).foregroundStyle(Theme.walk)
        }
    }
}
