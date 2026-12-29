import SwiftUI
import UIKit

/// Shows the app at the iPhone Duo's screen sizes inside an ordinary iPhone, scaled to fit, for testing and screenshots
/// (the Duo simulator can't be driven from the command line). Launch with -duo outside | portrait | landscape.
/// Sizes and the right-hand status strip follow Jero's measurements: outer 466×678, inner 669×951 (sideways 951×669).
enum DuoMode: String {
    case outside, portrait, landscape
    var size: CGSize {
        switch self {
        case .outside: return CGSize(width: 466, height: 678)
        case .portrait: return CGSize(width: 669, height: 951)
        case .landscape: return CGSize(width: 951, height: 669)
        }
    }
    /// The safe area the Duo gives an app: on the closed Duo, iOS keeps a strip on the right for the camera and clock.
    var insets: UIEdgeInsets {
        switch self {
        case .outside: return UIEdgeInsets(top: 10, left: 0, bottom: 10, right: 58)
        case .portrait: return UIEdgeInsets(top: 28, left: 0, bottom: 14, right: 0)
        case .landscape: return UIEdgeInsets(top: 20, left: 0, bottom: 14, right: 0)
        }
    }
    static var fromArguments: DuoMode? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-duo"), a.count > i + 1 else { return nil }
        return DuoMode(rawValue: a[i + 1])
    }
}

/// Hosts SwiftUI with an exact, chosen safe area (whatever the real phone's is).
final class FixedInsetController<C: View>: UIHostingController<C> {
    var want: UIEdgeInsets = .zero
    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        let a = additionalSafeAreaInsets, s = view.safeAreaInsets
        let fix = UIEdgeInsets(top: want.top - (s.top - a.top), left: want.left - (s.left - a.left),
                               bottom: want.bottom - (s.bottom - a.bottom), right: want.right - (s.right - a.right))
        if a != fix { additionalSafeAreaInsets = fix }
    }
}

final class DuoFrameController<C: View>: UIViewController {
    private let child: FixedInsetController<C>
    private let mode: DuoMode
    init(root: C, mode: DuoMode) {
        child = FixedInsetController(rootView: root)
        child.want = mode.insets
        self.mode = mode
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        addChild(child)
        view.addSubview(child.view)
        child.didMove(toParent: self)
        child.view.layer.cornerRadius = 22
        child.view.layer.masksToBounds = true
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let area = view.bounds.inset(by: view.safeAreaInsets).insetBy(dx: 6, dy: 6)
        let s = min(area.width / mode.size.width, area.height / mode.size.height)
        child.view.transform = .identity
        child.view.bounds = CGRect(origin: .zero, size: mode.size)
        child.view.center = CGPoint(x: area.midX, y: area.midY)
        child.view.transform = CGAffineTransform(scaleX: s, y: s)
    }
}

struct DuoFrame<C: View>: UIViewControllerRepresentable {
    let mode: DuoMode
    let root: C
    func makeUIViewController(context: Context) -> DuoFrameController<C> { DuoFrameController(root: root, mode: mode) }
    func updateUIViewController(_ c: DuoFrameController<C>, context: Context) {}
}
