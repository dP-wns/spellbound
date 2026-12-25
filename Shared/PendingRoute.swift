import Foundation

/// A note from the shield screen to the app: "open the gate". The shield button saves it, then iOS opens Spellbound.
enum PendingRoute {
    private static let key = "pendingRoute", timeKey = "pendingRouteAt"

    static func save(_ route: String) {
        AppGroup.defaults.set(route, forKey: key)
        AppGroup.defaults.set(Date().timeIntervalSince1970, forKey: timeKey)
    }

    /// Reads the note once. Old notes (over a minute) are dropped, so the gate never opens out of nowhere.
    static func take() -> String? {
        guard let route = AppGroup.defaults.string(forKey: key) else { return nil }
        let age = Date().timeIntervalSince1970 - AppGroup.defaults.double(forKey: timeKey)
        AppGroup.defaults.removeObject(forKey: key)
        AppGroup.defaults.removeObject(forKey: timeKey)
        return age >= 0 && age < 60 ? route : nil
    }
}
