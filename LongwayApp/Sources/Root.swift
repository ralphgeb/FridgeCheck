import SwiftUI

enum Layout {
    static let railWidth: CGFloat = 76
    /// Map and panel side by side from this page width (the opened Duo held sideways).
    static let splitWidth: CGFloat = 760
    static let panelWidth: CGFloat = 400
}

/// Chooses the layout from the window's shape, as Jero and Scout do:
/// an ordinary iPhone has tabs along the bottom; the iPhone Duo (closed, or opened either way) has the tabs
/// standing in a rail on the right. On the closed Duo the rail stands in the strip iOS keeps for the camera.
struct Root: View {
    @EnvironmentObject var model: AppModel
    @State private var stableSize: CGSize = .zero
    @AppStorage(Prefs.introKey) private var seenIntro = false

    private func usesRail(_ live: CGSize) -> Bool {
        let s = stableSize == .zero ? live : stableSize
        return s.height / max(s.width, 1) < 1.7 || s.width >= 640
    }

    var body: some View {
        GeometryReader { g in
            if usesRail(g.size) {
                let inset = g.safeAreaInsets.trailing
                let inColumn = inset > 40
                let reserve: CGFloat = inColumn ? 0 : Layout.railWidth
                HStack(spacing: 0) {
                    page(width: g.size.width - reserve, rail: true)
                    if !inColumn {
                        Rectangle().fill(Theme.card).frame(width: Layout.railWidth)
                            .overlay(alignment: .leading) { Rectangle().fill(Theme.line).frame(width: 0.5) }
                            .ignoresSafeArea()
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    Rail(selection: $model.tab, column: inColumn ? inset : Layout.railWidth)
                        .frame(width: inColumn ? inset : Layout.railWidth)
                        .offset(x: inColumn ? inset : 0)
                }
            } else {
                // On a walk the tab bar steps aside, so the walk has the whole panel (the back button returns).
                let showBar = model.tab != 0 || model.phase == .form
                ZStack(alignment: .bottom) {
                    page(width: g.size.width, rail: false)
                        .environment(\.tabBarSpace, showBar ? 84 : 12)
                    if showBar {
                        TabBar(selection: $model.tab)
                            .padding(.horizontal, 22).padding(.bottom, 2)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.9), value: showBar)
            }
        }
        .background(
            GeometryReader { m in Color.clear.onAppear { stableSize = m.size }.onChange(of: m.size) { _, n in stableSize = n } }
                .ignoresSafeArea().ignoresSafeArea(.keyboard)
        )
        .background(Theme.paper.ignoresSafeArea())
        .overlay { if !seenIntro { Welcome().transition(.opacity) } }
        .animation(.easeInOut(duration: 0.3), value: seenIntro)
        .preferredColorScheme(.light)
    }

    @ViewBuilder private func page(width: CGFloat, rail: Bool) -> some View {
        switch model.tab {
        case 1: ProgressScreen(wide: width >= Layout.splitWidth)
        case 2: SettingsView(wide: width >= Layout.splitWidth)
        default: PlanScreen(split: width >= Layout.splitWidth, rail: rail)
        }
    }
}

private let tabItems: [(String, String)] = [("Walk", "figure.walk"), ("Progress", "chart.bar.fill"), ("Settings", "slider.horizontal.3")]

/// Room the floating tab bar takes at the bottom of a page (0 when the tabs are in the Duo rail).
private struct TabBarSpaceKey: EnvironmentKey { static let defaultValue: CGFloat = 0 }
extension EnvironmentValues {
    var tabBarSpace: CGFloat {
        get { self[TabBarSpaceKey.self] }
        set { self[TabBarSpaceKey.self] = newValue }
    }
}

/// iPhone: three tabs in a floating pill near the bottom edge.
struct TabBar: View {
    @Binding var selection: Int
    @Namespace private var ns
    var body: some View {
        HStack(spacing: 4) {
            ForEach(tabItems.indices, id: \.self) { i in
                let on = selection == i
                Button { withAnimation(.snappy(duration: 0.3)) { selection = i } } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tabItems[i].1).font(.system(size: 19, weight: .semibold))
                        Text(tabItems[i].0).font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(on ? Theme.walk : Theme.ink)
                    .frame(maxWidth: .infinity).frame(height: 58)
                    .background {
                        if on { Capsule().fill(Theme.ink.opacity(0.07)).matchedGeometryEffect(id: "tab", in: ns) }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(5)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.7), lineWidth: 0.8))
        .shadow(color: .black.opacity(0.10), radius: 20, y: 8)
    }
}

/// iPhone Duo: the tabs standing in a column on the right, in reach of the thumb.
struct Rail: View {
    @Binding var selection: Int
    var column: CGFloat
    private var w: CGFloat { min(60, max(46, column - 12)) }
    var body: some View {
        VStack(spacing: 4) {
            ForEach(tabItems.indices, id: \.self) { i in
                let on = selection == i
                Button { selection = i } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tabItems[i].1)
                            .font(.system(size: 18, weight: .semibold))
                            .frame(width: w * 0.76, height: w * 0.76)
                            .background(on ? Theme.walk : .clear, in: Circle())
                            .foregroundStyle(on ? .white : Theme.ink)
                        Text(tabItems[i].0).font(.system(size: 10, weight: .semibold)).foregroundStyle(on ? Theme.walk : Theme.muted)
                    }
                    .frame(width: w, height: 68).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tabItems[i].0)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.vertical, 8)
        .background(Theme.card, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 0.5))
        .padding(.bottom, 12)
        .frame(maxHeight: .infinity, alignment: .bottom)
        .animation(.snappy(duration: 0.25), value: selection)
    }
}
