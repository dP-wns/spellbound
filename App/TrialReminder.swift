import Foundation
import UserNotifications

/// The reminder the paywall promises: one notification on day 2 of a free trial.
enum TrialReminder {
    static let id = "trial-reminder", route = "subscription"

    /// Apple can charge up to 24 hours before a trial ends, so that is the real last moment to cancel for free.
    static func lastFreeCancel(ends: Date) -> Date { ends.addingTimeInterval(-86_400) }

    /// 6 in the evening on the day after the trial began. With 3 free days that is always at least 5 hours before the last free cancel.
    static func fireDate(began: Date, ends: Date, calendar: Calendar = .current) -> Date {
        let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: began))!
        let evening = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: nextDay)!
        // Apple's test store squeezes 3 days into minutes: use the middle of the trial there.
        return evening < lastFreeCancel(ends: ends) ? evening : began.addingTimeInterval(ends.timeIntervalSince(began) / 2)
    }

    static func text(fires: Date, ends: Date) -> (title: String, body: String) {
        let us = Locale(identifier: "en_US"), last = lastFreeCancel(ends: ends)
        let by = last > fires ? last : ends
        return ("Your free trial ends \(ends.formatted(.dateTime.weekday(.wide).locale(us)))",
                "To pay nothing, cancel by \(by.formatted(.dateTime.weekday(.wide).hour().minute().locale(us))). To keep Pro, do nothing.")
    }

    /// Safe to repeat: the same id replaces the old one, and a reminder whose time has passed is never sent again.
    static func schedule(began: Date, ends: Date) {
        let at = fireDate(began: began, ends: ends), wait = at.timeIntervalSinceNow
        guard wait > 0 else { return }
        send(text(fires: at, ends: ends), after: wait)
    }
    static func cancel() { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id]) }

    static func send(_ t: (title: String, body: String), after: TimeInterval) {
        Notify.send(t.title, t.body, route: route, id: id, after: after)
    }

    #if DEBUG
    /// Schedules the real reminder for a trial that starts now, then sends the same text in 3 seconds. Prints both.
    static func test() async {
        let c = UNUserNotificationCenter.current(), ends = Date().addingTimeInterval(3 * 86_400)
        _ = try? await c.requestAuthorization(options: [.alert, .sound, .provisional])
        schedule(began: .now, ends: ends); schedule(began: .now, ends: ends)   // twice: must stay one
        try? await Task.sleep(for: .seconds(1))
        for r in await c.pendingNotificationRequests() { print("PENDING", r.identifier, (r.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate()?.formatted() ?? "-", r.content.title, "|", r.content.body) }
        send(text(fires: fireDate(began: .now, ends: ends), ends: ends), after: 3)
        try? await Task.sleep(for: .seconds(5))
        for n in await c.deliveredNotifications() { print("DELIVERED", n.request.identifier, n.request.content.title, n.request.content.userInfo) }
        schedule(began: .now, ends: ends); cancel()
        try? await Task.sleep(for: .seconds(1))
        print("AFTER CANCEL", await c.pendingNotificationRequests().count)
    }
    #endif
}
