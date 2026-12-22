import Foundation
import UserNotifications

/// Morning "the market moved" notes with the real headline of that morning (the market is
/// worked out ahead, so the note can say what actually happened), plus an evening streak nudge.
enum Notifier {
    static func requestAndSchedule(_ model: AppModel) {
        guard model.state.settings.notify, !model.demo else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { ok, _ in
            if ok { DispatchQueue.main.async { reschedule(model) } }
        }
    }

    static func reschedule(_ model: AppModel) {
        guard !model.demo else { return }
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard model.state.settings.notify, model.state.onboarded else { return }
        let m = MarketEngine.shared
        let cal = Calendar.current
        let name = model.state.profile.name
        m.ensure(model.today + 8)

        for ahead in 1...7 {
            let day = model.today + ahead
            let stories = model.brief(day)
            let lead = stories.first
            let content = UNMutableNotificationContent()
            if let lead, let t = lead.ticker, let c = Market.company(t) {
                content.title = "\(lead.move >= 0 ? "📈" : "📉") \(c.name.s) \(Fmt.pct(lead.move))"
                content.body = lead.title.s + " · " + tr("What will you do?", "ماذا ستفعل؟")
            } else if let lead {
                content.title = tr("The market moved overnight", "السوق تحرّك خلال الليل")
                content.body = lead.title.s
            } else {
                content.title = tr("Good morning\(name.isEmpty ? "" : ", \(name)")! ☀️", "صباح الخير\(name.isEmpty ? "" : " يا \(name)")! ☀️")
                content.body = tr("The market just opened. See what moved and why.", "السوق افتُتح للتو. شاهد ما تحرّك ولماذا.")
            }
            content.sound = .default
            var comps = cal.dateComponents([.year, .month, .day], from: m.date(of: day))
            comps.hour = model.state.settings.notifyHour
            comps.minute = model.state.settings.notifyMinute
            let req = UNNotificationRequest(identifier: "morning-\(day)", content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
            center.add(req)
        }

        // evening: keep the streak alive (only today, only if nothing learned yet)
        if !model.learnedToday, model.currentStreak > 0 {
            var comps = cal.dateComponents([.year, .month, .day], from: Date())
            comps.hour = 18
            comps.minute = 30
            if let when = cal.date(from: comps), when > Date() {
                let content = UNMutableNotificationContent()
                content.title = tr("🔥 \(model.currentStreak)-day streak", "🔥 سلسلة \(model.currentStreak) أيام")
                content.body = tr("A 3-minute lesson keeps it going.", "درس من ٣ دقائق يحافظ عليها.")
                content.sound = .default
                center.add(UNNotificationRequest(identifier: "streak", content: content,
                                                 trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
            }
        }
    }
}
