import UserNotifications

/// Local check-in notifications at 9:00 AM on the 1st, 10th, 15th, 22nd and the last day of each month.
/// Nothing leaves the device.
enum Reminder {
    private static let days = [1, 10, 15, 22]
    private static let lastDayCount = 12

    private static var allIDs: [String] {
        ["monthly-review"]
            + days.map { "check-day-\($0)" }
            + (0..<lastDayCount).map { "check-last-\($0)" }
    }

    static func enable() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if granted { schedule() }
        }
    }

    private static func content(_ body: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Money check-in"
        content.body = body
        content.sound = .default
        return content
    }

    /// Safe to call every time the app opens: it replaces the old schedule.
    static func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allIDs)

        for day in days {
            var when = DateComponents()
            when.day = day
            when.hour = 9
            when.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
            center.add(UNNotificationRequest(identifier: "check-day-\(day)",
                                             content: content("Open Calendar, mark what you paid and confirm your loan balances."),
                                             trigger: trigger))
        }

        // The last day changes length, so schedule the next 12 of them one by one.
        let cal = Calendar.current
        let now = Date()
        for i in 0..<lastDayCount {
            guard let month = cal.date(byAdding: .month, value: i, to: now),
                  let range = cal.range(of: .day, in: .month, for: month) else { continue }
            var when = cal.dateComponents([.year, .month], from: month)
            when.day = range.count
            when.hour = 9
            when.minute = 0
            guard let date = cal.date(from: when), date > now else { continue }
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
            center.add(UNNotificationRequest(identifier: "check-last-\(i)",
                                             content: content("Last day of the month. Time for your check-in."),
                                             trigger: trigger))
        }
    }

    static func disable() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allIDs)
    }
}
