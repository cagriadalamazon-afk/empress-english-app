import Foundation
import UserNotifications

/// Daily reminder that shows a new word in the notification itself.
enum Reminders {
    static let prefix = "ee.reminder."

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Schedules the next 7 days at `hour`, one word per day, replacing earlier reminders.
    static func schedule(hour: Int, levels: ClosedRange<WordLevel>, language: NativeLanguage,
                         title: String, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        await cancelAll()
        let calendar = Calendar.current
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: now),
                  var fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) else { continue }
            if fire <= now { fire = calendar.date(byAdding: .day, value: 7, to: fire) ?? fire }
            guard let word = WordBank.rotatingWord(at: fire, levels: levels, hours: 24) else { continue }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = "\(word.w) — \(word.meaning(in: language))"
            content.sound = .default
            content.userInfo = ["word": word.id]
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: prefix + "\(offset)", content: content, trigger: trigger))
        }
    }

    static func cancelAll() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })
    }

    /// Evening reminder when the streak would be lost: today if the learner hasn't studied yet, else tomorrow.
    static func scheduleStreakReminder(streak: Int, activeToday: Bool, title: String, body: String, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["ee.streak"])
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized, streak > 0 else { return }
        let calendar = Calendar.current
        let day = activeToday ? (calendar.date(byAdding: .day, value: 1, to: now) ?? now) : now
        guard var fire = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: day) else { return }
        if fire <= now { fire = calendar.date(byAdding: .day, value: 1, to: fire) ?? fire }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        try? await center.add(UNNotificationRequest(identifier: "ee.streak", content: content,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
    }

    /// Reminder two days before a free trial ends, as promised on the paywall.
    static func scheduleTrialReminder(trialDays: Int, title: String, body: String) async {
        guard trialDays > 2 else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: Double(trialDays - 2) * 86_400, repeats: false)
        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "ee.trialEnding", content: content, trigger: trigger))
    }
}
