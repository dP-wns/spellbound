import Foundation

/// Data shared between the app and its Screen Time extensions.
enum AppGroup {
    static let id = "group.com.example.spellbound"
    /// An empty file that says "someone is saving right now".
    static var lockFile: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)?.appendingPathComponent("save.lock") }
    static var defaults: UserDefaults { UserDefaults(suiteName: id) ?? .standard }
}
