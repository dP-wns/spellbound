import SwiftUI

// Depth, in three layers:
//   1. Air   : calm paper behind sheets and lists. The five tabs and setup use a Place instead (World.swift)
//   2. Cards : bright paper that floats on a soft shadow (reading)
//   3. Glass : real Liquid Glass on iOS 26, frosted on older phones (tapping)

/// Layer 1. The lit page behind every screen.
struct Air: View {
    var night = false
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: night ? [Color(hex: 0x2B2458), Color(hex: 0x1F1A3A), Color(hex: 0x17122E)]
                                             : [Color.airSky, Color.airSky], startPoint: .top, endPoint: .bottom)
                if night {
                    glow(Color(hex: 0xB5361F, alpha: 0.5), at: CGPoint(x: w * 0.5, y: h * 0.34), w * 0.85)
                    glow(Color(hex: 0x4C69D8, alpha: 0.3), at: CGPoint(x: w * 0.02, y: h * 0.48), w * 0.8)
                    glow(Color(hex: 0x4C69D8, alpha: 0.22), at: CGPoint(x: w * 0.95, y: h * 0.88), w * 0.8)
                }
            }
            .frame(width: w, height: h).clipped()
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
    private func glow(_ c: Color, at p: CGPoint, _ r: CGFloat) -> some View {
        RadialGradient(colors: [c, c.opacity(0)], center: .center, startRadius: 0, endRadius: r).frame(width: r * 2, height: r * 2).position(p)
    }
}

extension Color {
    /// The Spellbook's sky, thinned until small gray text reads well on it.
    static let airSky = Color(hex: 0xE8EDFF)
}

/// Layer 2. A bright card that floats.
struct FloatCard: ViewModifier {
    var radius: CGFloat = LookShape.card
    var pad: CGFloat = 18
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.onSheet) private var onSheet
    @ViewBuilder func body(content: Content) -> some View {
        if onSheet { content.padding(.top, 14) } else { card(content) }
    }
    private func card(_ content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return content
            .padding(pad)
            .background {
                shape.fill(LinearGradient(colors: [.white.opacity(solid ? 1 : 0.94), Color.panel.opacity(solid ? 1 : 0.8)], startPoint: .top, endPoint: .bottom))
                    .overlay(shape.strokeBorder(LinearGradient(colors: [.white, .white.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5))
                    .compositingGroup()
                    .shadow(color: Color(hex: 0x5A3A1C, alpha: 0.05), radius: 2, y: 1)
                    .shadow(color: Color(hex: 0x5A3A1C, alpha: 0.13), radius: 18, y: 10)
            }
    }
}

/// Layer 3. Glass for things you tap and things that hover over a picture.
struct GlassSurface<S: InsettableShape>: ViewModifier {
    var shape: S
    var tint: Color?
    var taps: Bool
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.colorScheme) private var scheme
    /// Without real glass: light pages get frosted white, the dark gate gets raised night, so its cream text stays readable.
    private var plain: Color {
        if scheme == .dark && tint == nil { return BookInk.nightRaised.opacity(solid ? 1 : 0.75) }
        return tint.map { solid ? Color(hex: 0xFFFCF4) : $0 } ?? .white.opacity(solid ? 0.95 : 0.25)
    }
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), !solid {
            content.glassEffect(.regular.tint(tint).interactive(taps), in: shape)
        } else {
            content
                .background {
                    shape.fill(.ultraThinMaterial).overlay(shape.fill(plain))
                        .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(scheme == .dark ? 0.35 : 0.9), .white.opacity(scheme == .dark ? 0.05 : 0.2)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
                        .compositingGroup().shadow(color: .black.opacity(0.14), radius: 14, y: 7)
                }
        }
    }
}

extension View {
    func floatCard(radius: CGFloat = LookShape.card, pad: CGFloat = 18) -> some View { modifier(FloatCard(radius: radius, pad: pad)) }
    func glassSurface<S: InsettableShape>(_ shape: S, tint: Color? = nil, taps: Bool = true) -> some View { modifier(GlassSurface(shape: shape, tint: tint, taps: taps)) }

    /// Light from above on a solid shape: bright top, soft edge. For buttons, bars, coins and seals.
    func lit<S: InsettableShape>(_ shape: S, _ strength: Double = 1) -> some View {
        overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.34 * strength), .white.opacity(0.04 * strength), .black.opacity(0.08 * strength)], startPoint: .top, endPoint: .bottom)).allowsHitTesting(false))
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.75 * strength), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 1).allowsHitTesting(false))
    }
}
