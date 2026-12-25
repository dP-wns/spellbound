import SwiftUI
import UserNotifications

@main
struct SpellboundApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var game = GameModel()
    @StateObject private var router = Router.shared
    @StateObject private var store = StoreManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(game)
                .environmentObject(router)
                .environmentObject(store)
                .onAppear { store.onChange = { game.reload() } }
                .preferredColorScheme(.light)
                .tint(.brand)
                .font(AppFont.text(16))   // anything without its own font
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        // Text size follows the iPhone's own setting until the user picks one in Me
        let system = application.preferredContentSizeCategory
        UserDefaults.standard.register(defaults: ["textSize": system >= .extraExtraExtraLarge ? 2 : system >= .extraLarge ? 1 : 0])
        // Sheet titles and their buttons use the app fonts too
        let ink = UIColor(Color.ink)
        UINavigationBar.appearance().titleTextAttributes = [.font: AppFont.ui(18, .bold, title: true), .foregroundColor: ink]
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: AppFont.ui(34, .bold, title: true), .foregroundColor: ink]
        UIBarButtonItem.appearance().setTitleTextAttributes([.font: AppFont.ui(16, .semibold, title: false)], for: .normal)
        return true
    }
    // Tapping a notification ("The gate is open, wizard") opens the right screen.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        if let route = response.notification.request.content.userInfo["route"] as? String {
            Task { @MainActor in Router.shared.open(route) }
        }
        completionHandler()
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler(notification.request.identifier == Notify.gateID ? [] : [.banner, .sound])   // the gate is already open
    }
}

enum Route: Identifiable, Equatable {
    case gate(UUID?)
    case result
    case newDragon
    case paywall
    var id: String {
        switch self {
        case .gate(let id): return "gate-\(id?.uuidString ?? "")"
        case .result: return "result"
        case .newDragon: return "newDragon"
        case .paywall: return "paywall"
        }
    }
}

@MainActor
final class Router: ObservableObject {
    static let shared = Router()
    @Published var route: Route?
    /// Goes up when a notification asks for the gate. RootView then opens it, the same way as from a sealed app.
    @Published var gateRequests = 0

    func open(_ s: String) {
        let p = s.components(separatedBy: "|")
        switch p.first {
        case "gate": PendingRoute.save(s); gateRequests += 1
        case "result": route = .result
        case TrialReminder.route: manageSubscription()
        default: break
        }
    }

    /// Apple's own page where a subscription is cancelled or changed.
    func manageSubscription() {
        if let u = URL(string: "https://apps.apple.com/account/subscriptions") { UIApplication.shared.open(u) }
    }
}
