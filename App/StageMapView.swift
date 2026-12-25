import SwiftUI

/// World 1 map: 10 dragons on a winding path, boss at the top.
struct StageMapView: View {
    @EnvironmentObject var game: GameModel
    @Environment(\.dismiss) private var dismiss
    @State private var selected: DragonInfo?

    private let xs: [CGFloat] = [0.5, 0.74, 0.3, 0.64, 0.28, 0.7, 0.36, 0.72, 0.34, 0.5]

    var body: some View {
        let cur = game.state.stage
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    GeometryReader { g in
                        let w = g.size.width
                        ZStack(alignment: .topLeading) {
                            Path { p in
                                for i in 0..<10 {
                                    let pt = point(i, w)
                                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                                }
                            }
                            .stroke(Color(hex: 0xF2D9A0), style: StrokeStyle(lineWidth: 18, lineCap: .round, lineJoin: .round))
                            Path { p in
                                for i in 0..<min(cur, 10) {
                                    let pt = point(i, w)
                                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                                }
                            }
                            .stroke(Color(hex: 0xFFD45C), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round, dash: [2, 12]))
                            ForEach(GameRules.dragons, id: \.stage) { d in
                                node(d, cur).position(point(d.stage - 1, w)).id(d.stage)
                            }
                        }
                    }
                    .frame(height: 1240)
                }
                .background(LinearGradient(colors: [Color(hex: 0x9BE07A), Color(hex: 0x6CC65A), Color(hex: 0x4FAE45)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
                .onAppear { DispatchQueue.main.async { proxy.scrollTo(min(cur, 10), anchor: .center) } }
            }
            .navigationTitle("World 1 · Fire Volcano")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .sheet(item: $selected) { d in detail(d, cur).presentationDetents([.medium]) }
        }
        .preferredColorScheme(.light)
    }

    private func point(_ i: Int, _ w: CGFloat) -> CGPoint {
        CGPoint(x: xs[i] * w, y: 1160 - CGFloat(i) * 112 - (i == 9 ? 30 : 0))
    }

    private func node(_ d: DragonInfo, _ cur: Int) -> some View {
        let done = d.stage < cur, now = d.stage == cur, boss = d.tier == "boss"
        let size: CGFloat = boss ? 104 : 78
        return Button { selected = d } label: {
            VStack(spacing: 4) {
                if boss { Text("WORLD BOSS").font(AppFont.text(ts(11), .heavy)).kerning(1.5).foregroundStyle(Color.gold) }
                ZStack {
                    Circle().fill(done ? Color(hex: 0xFFF6D6) : now ? Color.white : Color(hex: 0xE9E4F5))
                    dragonImage(d.stage).resizable().scaledToFit().padding(6)
                        .brightness(done || now ? 0 : -1).opacity(done || now ? 1 : 0.5)
                        .grayscale(done ? 0.35 : 0)
                }
                .frame(width: size, height: size)
                .overlay(Circle().stroke(done ? Color(hex: 0xFFC233) : now ? Color.fire : Color.white, lineWidth: 4))
                .shadow(color: now ? .fire.opacity(0.6) : .black.opacity(0.18), radius: now ? 16 : 6, y: 4)
                .overlay(alignment: .topLeading) {
                    Text(done ? "✓" : "\(d.stage)").font(AppFont.text(ts(13), .heavy))
                        .foregroundStyle(done ? Color(hex: 0x3A2800) : .white)
                        .frame(width: 26, height: 26).background(Circle().fill(done ? Color(hex: 0xFFC233) : now ? Color.fire : Color(hex: 0x9C95B0)))
                        .offset(x: -4, y: -4)
                }
                .overlay(alignment: .topTrailing) {
                    if now { wizardImage().resizable().scaledToFit().frame(width: 38).offset(x: 22, y: -28) }
                }
                Text(!done && !now && boss ? "???" : d.name).font(AppFont.text(ts(13), .heavy)).foregroundStyle(.white).shadow(color: .black.opacity(0.35), radius: 2, y: 1)
                Text(done ? "Defeated ✓" : now ? "\(game.state.bossHP) / \(d.hp) HP" : "\(d.hp) HP").font(AppFont.text(ts(11))).foregroundStyle(Color.muted)
            }
        }
        .buttonStyle(.plain)
    }

    private func detail(_ d: DragonInfo, _ cur: Int) -> some View {
        let locked = d.stage > cur
        return VStack(spacing: 10) {
            dragonImage(d.stage).resizable().scaledToFit().frame(height: 150)
                .brightness(locked && d.tier == "boss" ? -1 : 0)
            Text("Stage \(d.stage) · \(d.tier.capitalized)").font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            Text(d.name).font(AppFont.text(ts(22), .bold))
            Text("\"\(d.taunt)\"").font(AppFont.text(ts(13), .semibold)).foregroundStyle(Color.ink)
                .padding(10).background(RoundedRectangle(cornerRadius: 14).fill(Color.panel))
            HStack(spacing: 8) {
                fact("\(d.hp)", "HP", .hp); fact("\(d.hp / 6)", "gold reward", .gold)
            }
            if d.stage > GameRules.freeStageCap && !game.isPro {
                Text("🔒 Stages \(GameRules.freeStageCap + 1)+ need Spellbound Pro").font(AppFont.text(13)).foregroundStyle(Color.fire2)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.panel.ignoresSafeArea())
    }

    private func fact(_ v: String, _ l: String, _ c: Color) -> some View {
        VStack(spacing: 2) { Text(v).font(AppFont.text(ts(17), .bold)).foregroundStyle(c); Text(l).font(AppFont.text(ts(12))).foregroundStyle(Color.muted) }
            .frame(maxWidth: .infinity).glass(radius: 14, pad: 10)
    }
}

extension DragonInfo: Identifiable { var id: Int { stage } }
