import UserNotifications

/// A local notification on the 1st of every month at 9:00 AM. Nothing leaves the device.
enum Reminder {
    private static let id = "monthly-review"

    static func enable() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if granted { schedule() }
        }
    }

    static func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = "Review your subscriptions"
        content.body = "It's the 1st. Check your list and cancel what you don't use."
        content.sound = .default

        var when = DateComponents()
        when.day = 1
        when.hour = 9
        when.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func disable() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
