import SwiftUI
import FamilyControls

/// Home screen, Brainrot-style: one world scene, the fight in it, then a few frosted panels.
struct BattleView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @Binding var tab: Tab
    @State private var floatText: String?
    @State private var floatHeal = false
    @State private var shake = false
    @State private var showMap = false
    @AppStorage("arena") private var arenaTheme = ArenaTheme.volcano.rawValue

    private var s: GameState { game.state }
    private var theme: ArenaTheme { ArenaTheme(rawValue: arenaTheme) ?? .volcano }
    private var onDark: Bool { theme == .night }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                scene
                VStack(spacing: 12) {
                    tiles
                    WelcomeBackCard()
                    BreakBanner()
                    FirstDayChecklist()
                    if !s.isPro && s.stage >= GameRules.freeStageCap && s.bossHP <= 1 { proLock }
                    weekCard
                    sealCard
                    TodayStats()
                    Color.clear.frame(height: 110)
                }
                .padding(.horizontal, 16)
            }
        }
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(ProcessInfo.processInfo.arguments.contains("-bottom") ? .bottom : .top)
        .ignoresSafeArea(edges: .top)
        .background(LinearGradient(colors: [theme.ground[1], theme.floor], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .onChange(of: s.bossHP) { old, new in react(old: old, new: new) }
        .sensoryFeedback(trigger: s.bossHP) { old, new in new < old ? .impact(weight: .heavy) : .warning }
        .sheet(isPresented: $showMap) { StageMapView().environmentObject(game).onAppear { UserDefaults.standard.set(true, forKey: "mapSeen") } }
    }

    // MARK: Scene: top bar, taunt, wizard + dragon, big HP on the ground
    private var scene: some View {
        let pct = max(0, Int((Double(max(s.bossHP, 0)) / Double(s.dragon.hp) * 100).rounded()))
        return ZStack(alignment: .top) {
            WorldScene(theme: theme)
            VStack(spacing: 0) {
                topBar.padding(.horizontal, 16).padding(.top, 58)
                Spacer(minLength: 0)
                ZStack(alignment: .bottom) {
                    HStack(alignment: .bottom, spacing: -6) {
                        wizardImage().resizable().scaledToFit().frame(width: 82)
                            .shadow(color: .black.opacity(0.18), radius: 6, y: 6)
                        dragonImage(s.stage).resizable().scaledToFit().frame(width: 210)
                            .bob()
                            .offset(x: shake ? -10 : 0)
                            .shadow(color: floatHeal ? .good : .black.opacity(0.16), radius: floatHeal ? 20 : 8, y: 8)
                    }
                    .offset(x: -14)
                    if let t = floatText {
                        OutlinedText(text: t, size: 38, fill: floatHeal ? Color(hex: 0x7CF0A5) : Color(hex: 0xFFB067))
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .padding(.bottom, 190)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    Text("\"\(taunt)\"")
                        .font(AppFont.text(ts(TypeScale.caption), .semibold)).foregroundStyle(Color.ink)
                        .padding(.horizontal, 11).padding(.vertical, 9).frame(maxWidth: 156, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.panel))
                        .shadow(color: .black.opacity(0.1), radius: 6, y: 3)
                        .offset(x: -14, y: -54)
                }
                hpBlock.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 18)
            }
        }
        .frame(height: 560)
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            Button { showMap = true } label: {
                HStack(spacing: 7) {
                    Text("\(s.stage)").font(AppFont.text(ts(14), .black)).foregroundStyle(.white)
                        .frame(width: 26, height: 26).background(Circle().fill(Color.fire))
                    Text(s.dragon.name).font(AppFont.text(ts(14), .heavy)).foregroundStyle(Color.ink).lineLimit(1)
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(Color.muted)
                }
                .padding(.leading, 5).padding(.trailing, 12).padding(.vertical, 5)
                .background(Capsule().fill(Color.panel)).shadow(color: .black.opacity(0.1), radius: 6, y: 3)
            }
            .buttonStyle(.plain)
            Spacer(minLength: 4)
            Chip(text: "🔥 \(s.streak)", color: .fire2)
            #if DEBUG
            Menu {
                Button("⚡ Hit (+12)") { game.testHit() }
                Button("💀 Break a limit") { game.testBreak() }
                Button("🌙 Jump to midnight") { game.testMidnight(); router.route = .result }
                Button("👑 Finish the dragon") { game.testBigHit() }
                Button("🚪 Open the Gate") { router.route = .gate(game.spells.first?.id) }
                Button("↺ Reset game", role: .destructive) { game.testReset() }
            } label: { Image(systemName: "wand.and.stars").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.mana).frame(width: 32, height: 32).background(Circle().fill(Color.panel)) }
            #endif
        }
    }

    /// Big outlined HP % on the ground, like Brainrot's brain health.
    private var hpBlock: some View {
        let pct = max(0, Int((Double(max(s.bossHP, 0)) / Double(s.dragon.hp) * 100).rounded()))
        return VStack(spacing: 8) {
            OutlinedText(text: "\(pct)%", size: 58).fixedSize()
            GlossBar(value: Double(s.bossHP) / Double(s.dragon.hp), colors: [Color(hex: 0xFF6B6B), .hp], height: 14, segments: 10, track: Color.black.opacity(0.18))
                .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 2))
            Text("\(s.dragon.name) · \(max(s.bossHP, 0)) / \(s.dragon.hp) HP")
                .font(AppFont.text(ts(TypeScale.caption), .bold)).foregroundStyle(.white)
                .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
        }
    }

    // MARK: Panels
    private var tiles: some View {
        HStack(spacing: 10) {
            tile("heart.fill", Color(hex: 0xFF4D6D), "\(s.playerHP)", "your HP")
            tile("cup.and.saucer.fill", .brand, "\(s.breaksToday)", "breaks today")
            tile(game.todayStatus == 2 ? "sparkles" : game.todayStatus == 0 ? "moon.zzz.fill" : "checkmark.seal.fill",
                 .fire, game.todayStatus == 2 ? "×1.5" : game.todayStatus == 0 ? "—" : "×1.0", "tonight's bonus")
        }
    }

    private func tile(_ icon: String, _ c: Color, _ v: String, _ l: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 17, weight: .bold)).foregroundStyle(c)
            Text(v).font(AppFont.text(ts(20), .black)).foregroundStyle(Color.ink)
            Text(l).font(AppFont.text(ts(TypeScale.micro), .semibold)).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .frosted(radius: 20, pad: 12)
    }

    private var weekCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("This week").font(AppFont.text(ts(TypeScale.headline), .heavy))
                Spacer()
                Text("\(game.rankName) · \(s.keptDays) kept days").font(AppFont.text(ts(TypeScale.caption), .semibold)).foregroundStyle(Color.muted)
            }
            WeekStrip(history: s.history, todayStatus: game.todayStatus)
        }
        .frosted()
    }

    private var sealCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Sealed today").font(AppFont.text(ts(TypeScale.headline), .heavy))
                Spacer()
                Button { tab = .spells } label: {
                    Text(game.spells.isEmpty ? "Set up" : "Edit").font(AppFont.text(ts(TypeScale.caption), .bold)).foregroundStyle(Color.brand)
                }
            }
            .padding(.bottom, 6)
            if game.spells.isEmpty {
                Text("Pick the apps that feed your dragon to start the fight.")
                    .font(AppFont.text(ts(TypeScale.body))).foregroundStyle(Color.muted)
            }
            ForEach(Array(game.spells.enumerated()), id: \.element.id) { i, sp in
                if i > 0 { Divider().overlay(Color.cardLine) }
                SpellRow(spell: sp, day: s.today[sp.id] ?? SpellDay())
            }
        }
        .frosted()
    }

    private var proLock: some View {
        Button { router.route = .paywall } label: {
            HStack(spacing: 12) {
                Text("🔒").font(AppFont.text(24))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Stage \(s.stage + 1) is locked").font(AppFont.text(ts(TypeScale.headline), .heavy))
                    Text("Go Pro to land the final blow.").font(AppFont.text(ts(TypeScale.caption))).foregroundStyle(Color.muted)
                }
                Spacer()
                Text("PRO").font(AppFont.text(13, .black)).foregroundStyle(Color(hex: 0x3A2800))
                    .padding(.horizontal, 12).padding(.vertical, 6).background(Capsule().fill(Color(hex: 0xFFD45C)))
            }
            .frosted()
        }
        .buttonStyle(.plain)
    }

    private var taunt: String {
        if let line = s.log.first, line.hasPrefix("💀") { return GameRules.healTaunts[0] }
        return s.dragon.taunt
    }

    private func react(old: Int, new: Int) {
        let hit = new < old
        withAnimation(.spring(duration: 0.35)) {
            floatHeal = !hit
            floatText = hit ? "-\(old - new)" : "+\(new - old) HP"
        }
        withAnimation(.easeInOut(duration: 0.08).repeatCount(3, autoreverses: true)) { shake = hit }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { shake = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { withAnimation { floatText = nil; floatHeal = false } }
    }
}

/// One spell in today's list, with the real app icon from Screen Time.
struct SpellRow: View {
    var spell: Spell
    var day: SpellDay

    var body: some View {
        HStack(spacing: 12) {
            SpellIcon(selection: spell.selection, size: 42)
            VStack(alignment: .leading, spacing: 5) {
                Text(spell.name).font(AppFont.text(ts(TypeScale.body), .bold))
                Text(spell.isCurfew ? "Sealed \(spell.curfewText)" : spell.limitMinutes == 0 ? (spell.isMain ? "All day · breaks need a challenge" : "Locked all day") : "\(day.usedMinutes)+ / \(spell.limitMinutes) min")
                    .font(AppFont.text(ts(12))).foregroundStyle(Color.muted)
                if spell.limitMinutes > 0 && !spell.isCurfew {
                    GlossBar(value: Double(day.usedMinutes) / Double(spell.limitMinutes), colors: day.broken ? [.hp, .hp] : [Color.brandTop, .brand], height: 5)
                }
            }
            Text(status.0).font(AppFont.text(ts(12), .semibold)).foregroundStyle(status.1)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Capsule().fill(status.1.opacity(0.12)))
        }
        .padding(.vertical, 8)
    }

    private var status: (String, Color) {
        if day.broken { return ("Broken", .hp) }
        if spell.isCurfew { return (Monitoring.inCurfew(spell) ? "Sealed now" : "Holding", Monitoring.inCurfew(spell) ? .mana : .good) }
        let left = spell.limitMinutes - day.usedMinutes
        if spell.limitMinutes > 0 && left <= 5 { return ("\(max(left, 0)) min left", .fire2) }
        return ("Holding", .good)
    }
}

/// Shows the first real app icon of a selection (Apple's Label hides the actual app from us).
struct SpellIcon: View {
    var selection: FamilyActivitySelection
    var size: CGFloat = 38
    var body: some View {
        Group {
            if let app = selection.applicationTokens.first {
                Label(app).labelStyle(.iconOnly).scaleEffect(size / 24)
            } else if let cat = selection.categoryTokens.first {
                Label(cat).labelStyle(.iconOnly).scaleEffect(size / 24)
            } else {
                Image(systemName: "sparkles").font(.system(size: size * 0.45)).foregroundStyle(Color.fire2)
            }
        }
        .frame(width: size, height: size)
        .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(Color.ink.opacity(0.06)))
        .overlay(alignment: .bottomTrailing) {
            let extra = selection.applicationTokens.count + selection.categoryTokens.count - 1
            if extra > 0 {
                Text("+\(extra)").font(AppFont.text(ts(10), .heavy)).foregroundStyle(.white)
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .background(Capsule().fill(Color(hex: 0x3A2E28))).overlay(Capsule().stroke(Color.bg, lineWidth: 1.5))
                    .offset(x: 6, y: 5)
            }
        }
    }
}
