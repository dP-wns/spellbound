import SwiftUI

struct MeView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var store: StoreManager
    @EnvironmentObject var router: Router
    @State private var showMap = false
    @AppStorage("wizardName") private var name = "NightOwl"
    private var s: GameState { game.state }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenHeader(title: "Me", subtitle: "Your wizard, your progress, your settings.")
                HStack(spacing: 14) {
                    wizardImage().resizable().scaledToFit().frame(width: 70, height: 90)
                        .padding(6).background(RoundedRectangle(cornerRadius: 18).fill(LinearGradient(colors: [Color(hex: 0xDCE7FF), Color(hex: 0xEDE6FF)], startPoint: .top, endPoint: .bottom)))
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("Wizard name", text: $name).font(AppFont.text(ts(20), .bold))
                        Text("\(game.rankName) · Lv \(1 + s.xp / 500) · Stage \(s.stage)").font(AppFont.text(ts(13), .semibold)).foregroundStyle(Color.brand)
                        GlossBar(value: Double(s.xp % 500) / 500, colors: [Color(hex: 0x4B57D6), .mana], height: 7)
                        Text("\(s.xp % 500) / 500 XP").font(AppFont.text(ts(12))).foregroundStyle(Color.muted)
                    }
                }
                RankPath()
                WeekChart(history: s.history, todayDamage: 0)
                SectionTitle(title: "Victories", trailing: "\(s.victories.count) dragon\(s.victories.count == 1 ? "" : "s")").padding(.top, 4)
                VictoriesWall(victories: s.victories)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    stat("\(s.gold)", "gold", .gold)
                    stat("\(s.xp)", "XP", .mana)
                    stat("🔥 \(s.streak) · best \(s.bestStreak)", "day streak", .fire2)
                    stat("\(s.stage - 1)", "dragons defeated", .ink)
                }
                HStack(spacing: 8) {
                    stat("\(s.weekDamage)", "damage this week", .fire2)
                    stat("\(s.totalDamage)", "damage all time", .hp)
                }
                Button { showMap = true } label: {
                    HStack { Image(systemName: "map.fill"); Text("World map"); Spacer(); Image(systemName: "chevron.right") }
                        .font(AppFont.text(ts(15), .semibold)).foregroundStyle(Color.ink).glass()
                }
                .buttonStyle(.plain)
                SectionTitle(title: "Dragon Book", trailing: "\(min(s.stage, 10)) / 10 met")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                    ForEach(GameRules.dragons, id: \.stage) { d in
                        let met = d.stage <= s.stage
                        VStack(spacing: 2) {
                            dragonImage(d.stage).resizable().scaledToFit().frame(height: 70)
                                .brightness(met ? 0 : -1).opacity(met ? 1 : 0.45)
                            Text(met ? d.name : "???").font(AppFont.text(ts(12), .bold)).lineLimit(1)
                            Text(d.stage < s.stage ? "defeated" : d.stage == s.stage ? "fighting now" : "not met yet")
                                .font(AppFont.text(ts(10.5))).foregroundStyle(Color.muted)
                        }
                        .frame(maxWidth: .infinity).glass(radius: 14, pad: 8)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(d.stage == s.stage ? Color.fire2 : .clear, lineWidth: 1.5))
                    }
                }
                SectionTitle(title: "Design").padding(.top, 6)
                SectionTitle(title: "Text size").padding(.top, 6)
                TextSizePicker().glass(radius: 20, pad: 10)
                SectionTitle(title: "Settings").padding(.top, 6)
                VStack(spacing: 0) {
                    settingRow(s.isPro ? "★ Spellbound Pro" : "★ Get Spellbound Pro", s.isPro ? "Active" : "Free plan", gold: true) {
                        if !s.isPro { router.route = .paywall }
                    }
                    settingRow("Restore purchases", "") { Task { await store.restore() } }
                    settingRow("Screen Time access", game.authorized ? "Connected" : "Off") {
                        Task { await game.requestAccess() }
                    }
                    settingRow("Notifications", "Open Settings") {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    }
                    SetupSettings()
                    #if DEBUG
                    settingRow("🧪 Test Pro", s.isPro ? "On" : "Off") { store.setTestPro(!s.isPro) }
                    #endif
                }
                .background(RoundedRectangle(cornerRadius: 20).fill(Color.panel))
                .shadow(color: .cardShadow, radius: 12, y: 6)
                Text("Your data stays on this iPhone. Spellbound never sees what you watch.")
                    .font(AppFont.text(13)).foregroundStyle(Color.muted)
                Color.clear.frame(height: 110)
            }
            .padding(.horizontal, 16)
        }
        .sheet(isPresented: $showMap) { StageMapView().environmentObject(game) }
    }

    private func settingRow(_ t: String, _ v: String, gold: Bool = false, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack {
                Text(t).foregroundStyle(gold ? Color.gold : Color.ink).fontWeight(gold ? .bold : .regular)
                Spacer()
                Text(v).foregroundStyle(Color.muted)
                Image(systemName: "chevron.right").font(.system(size: ts(13), design: .look)).foregroundStyle(Color.muted)
            }
            .font(AppFont.text(ts(15))).padding(14)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 1) }
    }

    private func stat(_ v: String, _ l: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(v).font(AppFont.text(ts(20), .bold)).foregroundStyle(c)
            Text(l).font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading).glass()
    }
}
