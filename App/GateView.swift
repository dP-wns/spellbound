import SwiftUI

/// Opened from the "This app is sealed" notification: walk away, or beat a challenge for a short break.
struct GateView: View {
    @EnvironmentObject var game: GameModel
    @Environment(\.dismiss) private var dismiss
    var spellID: UUID?
    @State private var challenge: ChallengeKind?
    @State private var pickingBreak = false
    @State private var outcome: String?

    private var s: GameState { game.state }

    var body: some View {
        ZStack {
Meadow().ignoresSafeArea()
            VStack(spacing: 14) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill").font(.system(size: ts(12), weight: .bold)).foregroundStyle(Color.fire)
                        Text("Sealed").font(AppFont.text(ts(14), .bold))
                        ForEach(Array(game.foodList.applicationTokens.prefix(4)), id: \.self) { t in
                            Label(t).labelStyle(.iconOnly).scaleEffect(0.9).frame(width: 22, height: 22)
                        }
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Capsule().fill(Color.panel)).shadow(color: .cardShadow, radius: 6, y: 3)
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: ts(16), weight: .bold)).foregroundStyle(Color.muted) }
                }
                Text("\"Just one more? Go on. I'm sooo hungry, little wizard 😋\"")
                    .font(AppFont.text(ts(15), .semibold)).foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center).padding(12)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.panel)).shadow(color: .cardShadow, radius: 8, y: 4)
                dragonImage(s.stage).resizable().scaledToFit().frame(width: 210).bob()
                VStack(spacing: 4) {
                    HStack { Text(s.dragon.name); Spacer(); Text("\(s.bossHP) / \(s.dragon.hp)") }
                        .font(AppFont.text(ts(12))).foregroundStyle(Color.muted)
                    GlossBar(value: Double(s.bossHP) / Double(s.dragon.hp), colors: [Color(hex: 0xC2262B), .hp], height: 12, segments: 10)
                }
                .padding(.horizontal, 30)
                HStack(spacing: 8) {
                    stat("\(s.breaksToday)", "breaks today")
                    stat("\(max(0, GameRules.closeAppHitsPerDay - s.closeHitsToday))", "free hits left")
                    stat("🔥 \(s.streak)", "day streak")
                }
                Text("Walking away is a free hit. Every break **heals the dragon** and costs today's clean-day bonus.")
                    .font(AppFont.text(ts(14))).foregroundStyle(Color.muted).multilineTextAlignment(.center)
                Spacer()
                Button("Walk away · hit it for \(GameRules.walkAwayDamage) ⚔️") {
                    game.walkAway(); outcome = "walk"
                }
                .buttonStyle(ChunkyButton.fire)
                Button("Take a break") { challenge = ChallengeKind.pick() }
                    .buttonStyle(DarkButton())
            }
            .padding(20)

            if let o = outcome { resultCard(o) }
        }
        .onAppear { UserDefaults.standard.set(true, forKey: "triedGate") }
        .sensoryFeedback(.success, trigger: outcome)
        .fullScreenCover(item: $challenge) { k in
            ChallengeView(kind: k) { won in
                challenge = nil
                if won { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { pickingBreak = true } }
                else { game.walkAway(); outcome = "walk" }
            }
        }
        .sheet(isPresented: $pickingBreak) { breakPicker.presentationDetents([.medium]) }
    }

    private var breakPicker: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Challenge beaten 🎉").font(AppFont.text(ts(22), .heavy))
            Text("How long do you need? Shorter breaks heal the dragon less.")
                .font(AppFont.text(ts(15))).foregroundStyle(Color.muted)
            ForEach(GameRules.breakOptions, id: \.self) { m in
                Button {
                    game.takeBreak(m); pickingBreak = false; outcome = "break\(m)"
                } label: {
                    HStack {
                        Text("\(m) min").font(AppFont.text(ts(20), .heavy))
                        Spacer()
                        Text("dragon +\(GameRules.breakHeal(m)) HP").font(AppFont.text(ts(14), .semibold)).foregroundStyle(Color.hp)
                    }
                    .padding(16).glass(radius: 16, pad: 0).padding(.vertical, 0)
                }
                .buttonStyle(.plain)
            }
            Button("Never mind, I'll walk away") { pickingBreak = false; game.walkAway(); outcome = "walk" }
                .font(AppFont.text(ts(15), .semibold)).foregroundStyle(Color.muted).frame(maxWidth: .infinity)
        }
        .padding(22)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.panel.ignoresSafeArea())
        .preferredColorScheme(.light)
    }

    private func resultCard(_ o: String) -> some View {
        let walk = o == "walk"
        return VStack(spacing: 10) {
            Text(walk ? "⚔️" : "☕").font(AppFont.text(ts(56)))
            Text(walk ? "Gate held" : "Break started").font(AppFont.text(ts(26), .heavy))
            Text(walk ? "\(s.dragon.name) took \(GameRules.walkAwayDamage) damage.\nYou didn't even blink."
                      : "Your apps are open for \(o.dropFirst(5)) minutes.\nThen they seal again on their own.")
                .multilineTextAlignment(.center).foregroundStyle(Color.muted)
            Button(walk ? "Back to battle" : "Go") { dismiss() }.buttonStyle(ChunkyButton()).padding(.top, 10)
        }
        .padding(30).frame(maxWidth: .infinity, maxHeight: .infinity).background(.ultraThinMaterial)
    }

    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 2) { Text(v).font(AppFont.text(ts(18), .bold)); Text(l).font(AppFont.text(ts(12))).foregroundStyle(Color.muted) }
            .frame(maxWidth: .infinity).glass(radius: 14, pad: 10)
    }
}
