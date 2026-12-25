import Foundation
import UserNotifications

enum Notify {
    /// Backup for the one-tap button. The app cancels it when it opens in time.
    static let gateID = "gate-backup"
    static func cancelGate() {
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: [gateID])
        c.removeDeliveredNotifications(withIdentifiers: [gateID])
    }

    /// Shows a notification right away, or `after` some seconds. `route` tells the app which screen to open when tapped.
    static func send(_ title: String, _ body: String, route: String? = nil, id: String = UUID().uuidString, after: TimeInterval? = nil) {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        c.sound = .default
        if let route { c.userInfo = ["route": route] }
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: c,
            trigger: after.map { UNTimeIntervalNotificationTrigger(timeInterval: $0, repeats: false) }))
    }
}
