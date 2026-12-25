import SwiftUI

// =========================================================
// Shared building blocks. Colors, fonts and shapes come from Look/LookPalette.swift.
// =========================================================

/// Floating card. `glass` is the old name that shared screens still use.
extension View {
    func frosted(radius: CGFloat = 22, pad: CGFloat = 16) -> some View { floatCard(radius: radius, pad: pad) }
    func glass(radius: CGFloat = 16, pad: CGFloat = 12) -> some View { floatCard(radius: min(radius, LookShape.card), pad: pad) }
}

/// The type scale: only these sizes are used for text.
enum TypeScale {
    static let display: CGFloat = 34   // screen titles
    static let title: CGFloat = 22     // card titles, big names
    static let headline: CGFloat = 17  // row titles
    static let body: CGFloat = 15
    static let caption: CGFloat = 13
    static let micro: CGFloat = 11.5
}

/// Same header on every tab: big title + one quiet line.
struct ScreenHeader<Trailing: View>: View {
    var title: String
    var subtitle: String = ""
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(AppFont.title(ts(TypeScale.display), .bold)).kerning(-0.4).foregroundStyle(Color.ink)
                if !subtitle.isEmpty {
                    Text(subtitle).font(AppFont.text(ts(TypeScale.body), .medium)).foregroundStyle(Color.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            trailing.padding(.top, 6)
        }
        .padding(.top, 8)
    }
}
extension ScreenHeader where Trailing == EmptyView {
    init(title: String, subtitle: String = "") { self.init(title: title, subtitle: subtitle) { EmptyView() } }
}

/// Main button: a dark ink pill that floats and sinks when pressed.
struct ChunkyButton: ButtonStyle {
    var top = Color(hex: 0x453A66), mid = Color.ink, edge = Color(hex: 0x1A1430), text = Color.onFire
    func makeBody(configuration: Configuration) -> some View { ChunkyBody(cfg: configuration, s: self) }

    static var fire: ChunkyButton { ChunkyButton() }
    static var gold: ChunkyButton { ChunkyButton() }

    private struct ChunkyBody: View {
        let cfg: ButtonStyleConfiguration
        let s: ChunkyButton
        @Environment(\.isEnabled) private var enabled
        var body: some View {
            let down = cfg.isPressed && enabled
            let shape = Capsule(style: .continuous)
            cfg.label
                .font(AppFont.text(ts(18), .bold))
                .foregroundStyle(enabled ? s.text : Color.onDisabled)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .background {
                    shape.fill(LinearGradient(colors: enabled ? [s.top, s.mid] : [Color.disabled, Color.disabled], startPoint: .top, endPoint: .bottom))
                        .lit(shape, enabled ? 0.7 : 0.4)
                        .compositingGroup()
                        .shadow(color: enabled ? s.edge.opacity(down ? 0.25 : 0.38) : .clear, radius: down ? 5 : 14, y: down ? 2 : 9)
                }
                .scaleEffect(down ? 0.97 : 1)
                .animation(.spring(duration: 0.2), value: down)
        }
    }
}

/// Second choice: a glass pill.
struct DarkButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.text(ts(17), .semibold))
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .contentShape(Capsule())
            .modifier(SecondButtonFace())
            .opacity(configuration.isPressed ? 0.7 : 1).scaleEffect(configuration.isPressed ? 0.98 : 1).animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Glass over a scene; on white paper glass would vanish, so there it is a soft tint of ink.
private struct SecondButtonFace: ViewModifier {
    @Environment(\.onSheet) private var onSheet
    func body(content: Content) -> some View {
        if onSheet { content.background(Capsule().fill(Color.brand.opacity(0.1))) } else { content.glassSurface(Capsule(), tint: .white.opacity(0.45)) }
    }
}

/// Progress bar: a groove with a glossy filling.
struct GlossBar: View {
    var value: Double   // 0…1
    var colors: [Color]
    var height: CGFloat = 8
    var segments = 0
    var track: Color = Color.ink.opacity(0.1)
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(track.shadow(.inner(color: .black.opacity(0.22), radius: 2, y: 1)))
                if value > 0 {
                    Capsule().fill(colors.last ?? .brand).lit(Capsule())
                        .frame(width: max(g.size.height, min(1, value) * g.size.width))
                        .shadow(color: (colors.last ?? .brand).opacity(0.35), radius: 4, y: 2)
                }
            }
            .animation(.easeOut(duration: 0.8), value: value)
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// Small glass pill.
struct Chip: View {
    var text: String
    var color: Color = .ink
    var body: some View {
        Text(text)
            .font(AppFont.text(ts(14), .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 11).padding(.vertical, 6)
            .glassSurface(Capsule(), tint: .white.opacity(0.4), taps: false)
    }
}

/// Section header in the Brainrot style: big, bold, sentence case.
struct SectionTitle: View {
    var title: String
    var trailing: String = ""
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(AppFont.title(ts(20), .bold)).foregroundStyle(Color.ink)
            Spacer()
            Text(trailing).font(AppFont.text(ts(13), .semibold)).foregroundStyle(Color.muted)
        }
    }
}

/// Big number or name in storybook serif.
struct OutlinedText: View {
    var text: String
    var size: CGFloat = 64
    var fill: Color = .ink
    var stroke: Color = .clear
    var body: some View {
        Text(text).font(AppFont.title(size, .bold))
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(fill)
    }
}

/// Little bobbing motion for characters.
struct Bob: ViewModifier {
    @State private var up = false
    @Environment(\.accessibilityReduceMotion) private var still
    func body(content: Content) -> some View {
        content
            .offset(y: up ? -7 : 0)
            .onAppear { guard !still else { return }; withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { up = true } }
    }
}
extension View { func bob() -> some View { modifier(Bob()) } }

// MARK: - Scenery

/// The backdrop behind onboarding, paywall, challenges and other shared screens.
struct Meadow: View {
    var hillHeight: CGFloat = 150
    var place: Place = .sand
    var body: some View { PaperWorld(place: place) }
}
