import SwiftUI

/// A ready-made spellbook: which apps, how long, and how hard it is in plain words.
struct PresetCard: View {
    var bundle: SpellBundle
    var wide = false
    var selected = false
    var body: some View {
        TomeCard(art: TomeArt.bundle(bundle.id), title: bundle.name, rule: bundle.plainLimit, note: wide ? "A good first spell" : bundle.level.word, wide: wide, selected: selected) {
            if !bundle.brands.isEmpty { AppRow(count: bundle.brands.count) { BrandIcon(brand: bundle.brands[$0], size: $1) } }
        }
        .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(bundle.name), \(bundle.plainLimit), \(bundle.level.word). \(bundle.apps)")
    }
}

/// Cards sink a little when pressed.
struct PressCard: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.97 : 1).animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}
/// Pills, rows and round buttons: they give way under the finger. Nothing on the page may ignore a tap.
struct PressSoft: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var still
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label.opacity(down ? 0.6 : 1).scaleEffect(down && !still ? 0.96 : 1).animation(.easeOut(duration: down ? 0.08 : 0.22), value: down)
    }
}
extension ButtonStyle where Self == PressSoft { static var press: PressSoft { PressSoft() } }

extension SpellBundle {
    enum Level {
        case easy, medium, hard
        var word: String { self == .easy ? "Easy" : self == .medium ? "Medium" : "Hard" }
    }
    var level: Level {
        if curfew != nil { return .medium }
        return minutes == 0 ? .hard : minutes >= 45 ? .easy : .medium
    }
    var plainLimit: String {
        if let c = curfew { return "\(Self.hour(c.0)) to \(Self.hour(c.1))" }
        return minutes == 0 ? "Locked all day" : minutes == 60 ? "1 hour a day" : "\(minutes) min a day"
    }
    static func hour(_ m: Int) -> String {
        let h = m / 60, min = m % 60
        return "\((h + 11) % 12 + 1)\(min == 0 ? "" : String(format: ":%02d", min)) \(h < 12 ? "AM" : "PM")"
    }
}

extension Spell {
    /// "11 PM to 7 AM", the same words the ready-made spells use.
    var bedtime: String {
        guard let a = curfewStart, let b = curfewEnd else { return "" }
        return "\(SpellBundle.hour(a)) to \(SpellBundle.hour(b))"
    }
    var level: SpellBundle.Level { isCurfew ? .medium : limitMinutes == 0 ? .hard : limitMinutes >= 45 ? .easy : .medium }
}
