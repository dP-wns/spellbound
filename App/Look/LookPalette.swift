import SwiftUI

// The Living Spellbook: warm lit paper, floating cards, glass controls.
// Ink blue is you and what you tap. Vermilion is the dragon. Same colors everywhere.

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: alpha)
    }
    // Surfaces
    static let bg = Color(hex: 0xF6EEDC)
    static let bg2 = Color(hex: 0xFBF5E6)
    static let panel = Color(hex: 0xFFFCF4)
    static let line = Color(hex: 0x2A2140, alpha: 0.1)
    /// Light edge of a floating card.
    static let cardLine = Color.white.opacity(0.9)
    static let cardShadow = Color(hex: 0x5A3A1C, alpha: 0.14)
    // Text
    static let ink = Color(hex: 0x2A2140)
    static let muted = Color(hex: 0x6A5F78)
    // Actions
    static let brand = Color(hex: 0x2F4BB8)
    static let brandTop = Color(hex: 0x4C69D8)
    static let brandEdge = Color(hex: 0x1D3187)
    static let onBrand = Color.white
    // The dragon and damage
    static let fire = Color(hex: 0xB5361F)
    static let fire2 = fire
    static let hp = fire
    static let onFire = Color(hex: 0xFFFAEE)
    // You
    static let you = brand
    static let mana = brand
    // Rewards. goldLeaf is for shapes only, never for text on paper.
    static let gold = Color(hex: 0x7F5A0E)
    static let goldLeaf = Color(hex: 0xE0A52E)
    static let good = Color(hex: 0x2F7048)
    static let disabled = Color(hex: 0xE3DFEA)
    static let onDisabled = Color(hex: 0x5E5470)
}

extension Font.Design {
    /// Body text and controls.
    static let look = Font.Design.default
    /// Titles, names and big numbers.
    static let lookTitle = Font.Design.serif
}

enum LookShape {
    static let card: CGFloat = 26
    static let button: CGFloat = 28
}

func dragonImage(_ stage: Int) -> Image { Image("dragon\((max(stage, 1) - 1) % 10 + 1)-ink") }
func wizardImage() -> Image { Image("wizard-ink") }
