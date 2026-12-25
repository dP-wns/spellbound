import ManagedSettings
import ManagedSettingsUI
import UIKit

/// The screen Apple shows over a sealed app. We can only set icon, texts, colors and 2 buttons.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        make(application.localizedDisplayName ?? "This app")
    }
    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        make(application.localizedDisplayName ?? category.localizedDisplayName ?? "This app")
    }
    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        make(webDomain.domain ?? "This site")
    }
    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        make(webDomain.domain ?? "This site")
    }

    private func make(_ name: String) -> ShieldConfiguration {
        let s = Store.state()
        let hitsLeft = GameRules.closeAppHitsPerDay - s.closeHitsToday
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialLight,
            backgroundColor: UIColor(red: 0.945, green: 0.93, blue: 0.98, alpha: 0.96),
            icon: UIImage(named: "ShieldDragon"),
            title: .init(text: "\(name) is sealed", color: UIColor(red: 0.12, green: 0.105, blue: 0.18, alpha: 1)),
            subtitle: .init(text: "\(s.dragon.name) is guarding this app.\nWalk away and it takes a hit.",
                            color: UIColor(red: 0.49, green: 0.46, blue: 0.57, alpha: 1)),
            primaryButtonLabel: .init(text: hitsLeft > 0 ? "Close app · +\(GameRules.closeAppDamage) damage" : "Close app",
                                      color: .white),
            primaryButtonBackgroundColor: UIColor(red: 0.184, green: 0.42, blue: 1.0, alpha: 1),
            secondaryButtonLabel: .init(text: "Face the dragon", color: UIColor(red: 0.184, green: 0.42, blue: 1.0, alpha: 1)))
    }
}
