import SwiftUI

/// Midnight result: yesterday's damage counts up.
struct ResultView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @State private var shown = 0

    var body: some View {
        let r = game.state.lastResult ?? DayResult(day: "")
        VStack(spacing: 14) {
            Text(r.day).font(AppFont.text(ts(13))).foregroundStyle(Color.muted).padding(.top, 20)
            Text(r.clearedStage != nil ? "Dragon defeated!" : r.combo ? "Strong day, wizard." : r.damage > 0 ? "Not bad, wizard." : "The dragon ate well.")
                .font(AppFont.text(ts(30), .bold))
            dragonImage(r.clearedStage ?? game.state.stage).resizable().scaledToFit().frame(width: 190).bob()
                .grayscale(r.clearedStage != nil ? 0.7 : 0).rotationEffect(.degrees(r.clearedStage != nil ? 80 : 0))
            OutlinedText(text: "\(shown)", size: 72, fill: Color(hex: 0xFFB067))
            Text("damage dealt yesterday").font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            if let m = r.milestone {
                HStack(spacing: 10) {
                    Text("🏅").font(AppFont.text(ts(30)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(m)-day streak!").font(AppFont.text(ts(17), .heavy)).foregroundStyle(Color.gold)
                        Text("Milestone bonus +\(r.milestoneGold) gold").font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
                    }
                    Spacer()
                }
                .glass()
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.gold.opacity(0.6), lineWidth: 1.5))
            }
            VStack(spacing: 6) {
                line("Spells kept", "\(r.kept) / \(r.total)")
                line("Combo", r.combo ? "x1.5" : "—")
                line("Gold", "+\(r.gold)")
                line("XP", "+\(r.xp)")
            }
            Spacer()
            Button("Continue") {
                game.markResultSeen()
                router.route = nil
                if game.state.newDragonStage != nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { router.route = .newDragon }
                }
            }
            .buttonStyle(ChunkyButton())
        }
        .padding(20)
        .background(Meadow().ignoresSafeArea())
        .onAppear {
            let target = r.damage
            for i in 0...30 {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.03) { shown = target * i / 30 }
            }
        }
    }

    private func line(_ l: String, _ v: String) -> some View {
        HStack { Text(l); Spacer(); Text(v).bold() }.font(AppFont.text(ts(14))).glass(radius: 12, pad: 10)
    }
}

/// "A new dragon appears" after a stage is cleared.
struct NewDragonView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @State private var appeared = false

    var body: some View {
        let d = game.state.dragon
        VStack(spacing: 10) {
            Text("STAGE \(d.stage) · NEW DRAGON").font(AppFont.text(ts(13), .heavy)).kerning(3).foregroundStyle(Color.fire2).padding(.top, 30)
            OutlinedText(text: d.name, size: 36)
            dragonImage(d.stage).resizable().scaledToFit().frame(width: 270)
                .scaleEffect(appeared ? 1 : 0.3).opacity(appeared ? 1 : 0).brightness(appeared ? 0 : 1)
            Text("\"\(d.taunt)\"").font(AppFont.text(ts(14), .bold)).foregroundStyle(Color.ink)
                .padding(12).background(RoundedRectangle(cornerRadius: 16).fill(Color.panel)).padding(.horizontal, 20)
            HStack(spacing: 8) {
                fact("\(d.hp)", "HP", .hp)
                fact(d.tier.capitalized, "type", .fire2)
            }
            .padding(.horizontal, 20)
            Spacer()
            Button("Start Stage \(d.stage) ⚔️") { game.dismissNewDragon(); router.route = nil }
                .buttonStyle(ChunkyButton()).padding(20)
        }
        .frame(maxWidth: .infinity)
        .background(ZStack { Meadow(); RadialGradient(colors: [Color(hex: 0xFFE08A).opacity(0.7), .clear], center: .init(x: 0.5, y: 0.35), startRadius: 10, endRadius: 320) }.ignoresSafeArea())
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.55).delay(0.2)) { appeared = true } }
    }

    private func fact(_ v: String, _ l: String, _ c: Color) -> some View {
        VStack(spacing: 2) { Text(v).font(AppFont.text(ts(17), .bold)).foregroundStyle(c); Text(l).font(AppFont.text(ts(12))).foregroundStyle(Color.muted) }
            .frame(maxWidth: .infinity).glass(radius: 14, pad: 10)
    }
}
