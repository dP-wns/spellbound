import SwiftUI

/// A glass bar that hovers over the page. The dragon's health stays in sight as a ring.
struct BookDock: View {
    @Binding var tab: Tab
    var bossFraction: Double
    @Namespace private var move
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        HStack(spacing: 0) {
            item(.spells, "Spells", "book.closed.fill"); item(.clan, "Clan", "shield.lefthalf.filled"); item(.battle, "Battle", "flame.fill")
            item(.ranks, "Ranks", "trophy.fill"); item(.me, "Me", "wand.and.stars")
        }
        .padding(6)
        .glassSurface(Capsule(), tint: .white.opacity(0.72), taps: false)
        .shadow(color: Color(hex: 0x5A3A1C, alpha: 0.24), radius: 20, y: 10)
        .padding(.horizontal, 14).padding(.bottom, 2)
        .sensoryFeedback(.selection, trigger: tab)
    }

    private func item(_ t: Tab, _ label: String, _ icon: String) -> some View {
        let on = tab == t, dragon = t == .battle
        return Button { withAnimation(still ? nil : .spring(duration: 0.35, bounce: 0.25)) { tab = t } } label: {
            VStack(spacing: 3) {
                ZStack {
                    if dragon {
                        Circle().stroke(Color.ink.opacity(0.12), lineWidth: 3).frame(width: 30, height: 30)
                        Circle().trim(from: 0, to: bossFraction).stroke(Color.fire, style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90)).frame(width: 30, height: 30)
                    }
                    Image(systemName: icon).font(.system(size: dragon ? 14 : 18, weight: .semibold)).foregroundStyle(dragon ? Color.fire : on ? Color.brand : Color.muted)
                }
                .frame(height: 30)
                Text(label).font(.bookSans(BookSize.tab, on ? .bold : .medium)).foregroundStyle(on ? Color.brand : Color.muted).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 6)
            .background {
                if on { Capsule().fill(Color.brand.opacity(0.12)).shadow(color: .clear, radius: 0).matchedGeometryEffect(id: "tab", in: move) }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.press)
        .accessibilityLabel(dragon ? "Battle, dragon at \(Int((bossFraction * 100).rounded())) percent" : label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
