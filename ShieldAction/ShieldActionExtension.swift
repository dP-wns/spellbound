import ManagedSettings
import Foundation

/// Handles the two shield buttons.
class ShieldActionExtension: ShieldActionDelegate {

    override func handle(action: ShieldAction, for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, spell: ShieldControl.spell(for: application), completionHandler)
    }
    override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, spell: ShieldControl.spell(for: webDomain), completionHandler)
    }
    override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, spell: ShieldControl.spell(for: category), completionHandler)
    }

    private func respond(_ action: ShieldAction, spell: Spell?, _ done: @escaping (ShieldActionResponse) -> Void) {
        switch action {
        case .primaryButtonPressed:
            // Saying no = a free hit (first 3 per day count).
            Store.update { s in
                guard s.closeHitsToday < GameRules.closeAppHitsPerDay else { return }
                s.closeHitsToday += 1
                Store.dealDamage(GameRules.closeAppDamage, "Closed \(spell?.name ?? "a sealed app")", in: &s)
            }
            done(.close)
        case .secondaryButtonPressed:
            let route = "gate" + (spell.map { "|" + $0.id.uuidString } ?? "")
            if #available(iOS 26.5, *) {
                PendingRoute.save(route)
                // If iOS does not open Spellbound, this shows up 3 seconds later and does the same job.
                Notify.send("This app is sealed 🔒", "Tap here to face the dragon.", route: route, id: Notify.gateID, after: 3)
                done(.openParentalControlsApp)
            } else {
                // Older iOS can't open our app from here, so we send a notification that does.
                Notify.send("This app is sealed 🔒", "Tap here to face the dragon.", route: route)
                done(.close)
            }
        @unknown default:
            done(.close)
        }
    }
}
