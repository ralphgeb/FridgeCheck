import Foundation
import UIKit

/// Anonymous numbers for the dashboard at halopro.xyz/lamlim/stats: how many people play, for how long, how far they get,
/// where they get stuck, and what they buy. There is no name, email, advertising ID or location: each phone gets a random ID
/// the first time the game opens, and the country comes from the phone's region setting.
///
/// Events wait in a small queue (kept across launches) and go to the `lamlim-stats` Cloudflare Worker
/// (`LamlimApp/stats-worker`) in batches: every 30 seconds while playing and when the game goes to the background.
/// Nothing is sent from the simulator or during test runs, and TestFlight copies are marked so the dashboard can leave them out.
final class Analytics {
    static let shared = Analytics()
    static let endpoint = URL(string: "https://lamlim-stats.ralph-gebara.workers.dev/e")!

    let uid: String
    private(set) var sid = UUID().uuidString
    private var firstOpen = false
    private var sessionStart = Date()
    private var active = false
    private var sending = false
    private var timer: Timer?
    private var queue: [[String: Any]]
    private let lock = NSLock()
    private let d = UserDefaults.standard

    private init() {
        if let u = d.string(forKey: "an.uid") { uid = u } else {
            uid = UUID().uuidString
            d.set(uid, forKey: "an.uid")
            firstOpen = true
        }
        queue = (d.array(forKey: "an.queue") as? [[String: Any]]) ?? []
    }

    /// Off in the simulator and in screenshot / check runs.
    private var off: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        let a = Demo.args
        return a.contains("-check") || a.contains("-dump") || a.contains("-autoplay") || a.contains("-noanalytics")
        #endif
    }

    /// TestFlight and Xcode copies (their receipt is a sandbox one): counted apart on the dashboard.
    private let test: Bool = {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }()

    private static let device: String = {
        var s = utsname(); uname(&s)
        return withUnsafePointer(to: &s.machine) { $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) } }
    }()

    // MARK: Events

    /// Records one event. `level` is 1-based; `num` is a number (seconds, coins, price); `str` a short word (room, kind, product).
    func log(_ name: String, level: Int? = nil, num: Double? = nil, str: String? = nil) {
        guard !off else { return }
        let info = Bundle.main.infoDictionary
        var e: [String: Any] = [
            "n": name, "u": uid, "s": sid, "t": Int(Date().timeIntervalSince1970 * 1000),
            "v": info?["CFBundleShortVersionString"] as? String ?? "", "b": info?["CFBundleVersion"] as? String ?? "",
            "l": Lang.english ? "en" : "ar", "r": Locale.current.region?.identifier ?? "", "d": Self.device,
            "o": UIDevice.current.systemVersion, "x": test ? 1 : 0,
        ]
        if let level { e["lv"] = level }
        if let num { e["num"] = num }
        if let str { e["str"] = String(str.prefix(60)) }
        lock.lock()
        queue.append(e)
        if queue.count > 2000 { queue.removeFirst(queue.count - 2000) }   // a phone offline for weeks keeps the newest
        d.set(queue, forKey: "an.queue")
        lock.unlock()
    }

    /// The game came to the front: a new session.
    func began() {
        guard !active else { return }
        active = true
        sid = UUID().uuidString
        sessionStart = Date()
        if firstOpen { log("first_open"); firstOpen = false }
        log("session_start")
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.flush() }
        flush()
    }

    /// The game went to the background: the session ends and everything waiting is sent.
    func ended() {
        guard active else { return }
        active = false
        timer?.invalidate(); timer = nil
        log("session_end", num: Date().timeIntervalSince(sessionStart).rounded())
        var task: UIBackgroundTaskIdentifier = .invalid
        task = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(task) }
        flush { UIApplication.shared.endBackgroundTask(task) }
    }

    // MARK: Sending

    func flush(_ done: (() -> Void)? = nil) {
        lock.lock()
        let batch = Array(queue.prefix(300))
        guard !off, !sending, !batch.isEmpty, let body = try? JSONSerialization.data(withJSONObject: ["events": batch]) else {
            lock.unlock(); done?(); return
        }
        sending = true
        lock.unlock()
        var r = URLRequest(url: Self.endpoint, timeoutInterval: 15)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = body
        URLSession.shared.dataTask(with: r) { [weak self] _, resp, _ in
            guard let self else { return }
            self.lock.lock()
            if let h = resp as? HTTPURLResponse, (200..<300).contains(h.statusCode) || h.statusCode == 400 {
                // sent (or refused as malformed, which retrying won't fix): drop them from the queue
                self.queue.removeFirst(min(batch.count, self.queue.count))
                self.d.set(self.queue, forKey: "an.queue")
            }
            self.sending = false
            self.lock.unlock()
            done?()
        }.resume()
    }
}
