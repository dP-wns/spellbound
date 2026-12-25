import SwiftUI

/// Home: today's page in the chapter of the current dragon.
struct BookBattleView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @Binding var tab: Tab
    @Environment(\.accessibilityReduceMotion) private var still
    @AppStorage("arena") private var arena = ArenaTheme.volcano.rawValue
    @State private var hit: BookHit?
    @State private var shake: CGFloat = 0
    @State private var struck = false
    @State private var showMap = false
    @State private var showTests = false
    @State private var landed = BookBattleView.entered
    @State private var pokes = 0
    @State private var thud = 0
    /// The dragon makes its entrance once per launch, not on every visit to the tab.
    private static var entered = false

    private struct Beat: Equatable { var stage: Int; var hp: Int }
    private var s: GameState { game.state }
    private var hp: Int { max(s.bossHP, 0) }
    /// No all-day seal yet, even if an extra spell has apps.
    private var noSeal: Bool { game.breakEnds == nil && (game.mainSeal?.isEmpty ?? true) }
    private var nothingPicked: Bool { game.spells.allSatisfy { $0.isEmpty } }

    var body: some View {
        let world = ArenaTheme(rawValue: arena) ?? .volcano
        WorldPage(sky: BookScene.sky(world), ground: 64) {
            header
            BookFighters(stage: s.stage, height: fit(noSeal ? 262 : 284, 164), struck: struck, landed: landed || still, squash: pokes + thud) { pokes += 1 }
                .modifier(BookShake(t: shake))
                .overlay(alignment: .topLeading) {
                    if let hit { BookHitBlot(hit: hit).offset(x: 4, y: 6).transition(still ? .opacity : .scale(scale: 0.3).combined(with: .opacity)) }
                }
                .padding(.top, fit(14, 6))
        } scene: {
            BookScene(theme: world, open: true).frame(height: fit(noSeal ? 414 : 436, 312))
        } content: {
            health.padding(.top, -84)   // sits on the edge between the scene and the sheet
            if game.sealStatus == .broken { BookSealLine() }
            VStack(alignment: .leading, spacing: 0) {
                BookProse(parts: day)
                if game.sealStatus != .broken { BookSealLine() }
                if noSeal { Button("Choose your apps") { tab = .spells }.buttonStyle(ChunkyButton()).padding(.top, 16) }
            }
            .floatCard().padding(.top, 8)
            BookBreakNote()
            if !s.isPro && s.stage >= GameRules.freeStageCap && s.bossHP <= 1 { BookProNote() }
            BookWelcomeNote()
            BookFirstDay(openMap: { showMap = true })
            BookSection("This week", note: "\(game.rankName), \(BookText.count(s.keptDays, "kept day"))") {
                BookWeek(history: s.history, today: game.todayStatus)
            }
            sealed
            BookUsage(tab: $tab)
        }
        .onAppear {
            guard !Self.entered else { return }
            Self.entered = true
            guard !still else { return }
            withAnimation(.easeIn(duration: 0.32).delay(0.2)) { landed = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) { thud = 1 }   // feet touch the ground
        }
        .sensoryFeedback(.impact(weight: .light), trigger: pokes)
        .sensoryFeedback(.impact(weight: .heavy), trigger: thud)
        .onChange(of: Beat(stage: s.stage, hp: s.bossHP)) { old, new in react(old, new) }
        .sensoryFeedback(trigger: s.bossHP) { old, new in new < old ? .impact(weight: .heavy) : .warning }
        .sheet(isPresented: $showMap) { BookMapView().environmentObject(game) }
        #if DEBUG
        .onAppear { 
            switch UserDefaults.standard.string(forKey: "bookOpen") {
            case "map": showMap = true
            case "working": DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { game.sealStatus = .working }
            case "poke": DispatchQueue.main.asyncAfter(deadline: .now() + 2) { pokes += 1 }
            case "hit": DispatchQueue.main.asyncAfter(deadline: .now() + 2) { game.testHit() }
            case "heal": DispatchQueue.main.asyncAfter(deadline: .now() + 2) { game.act { Store.takeBreak(10, in: &$0) } }
            default: break
            }
        }
        .confirmationDialog("Test tools", isPresented: $showTests) {
            Button("Hit (12)") { game.testHit() }
            Button("Break a limit") { game.testBreak() }
            Button("Jump to midnight") { game.testMidnight(); router.route = .result }
            Button("Finish the dragon") { game.testBigHit() }
            Button("Open the Gate") { router.route = .gate(game.spells.first?.id) }
            Button("Reset game", role: .destructive) { game.testReset() }
        }
        #endif
    }

    // MARK: Chapter line and name
    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Button { showMap = true } label: {
                    HStack(spacing: 7) { Image(systemName: "map.fill"); Text("Chapter \(s.stage)") }
                        .font(.bookSans(BookSize.caption, .semibold)).foregroundStyle(Color.brand).padding(.horizontal, 12).padding(.vertical, 8)
                        .glassSurface(Capsule(), tint: .white.opacity(0.35)).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.press).accessibilityLabel("Chapter \(s.stage), open the map")
                Spacer(minLength: 0)
                HStack(spacing: 6) { Image(systemName: "flame.fill").foregroundStyle(Color.fire); Text("\(s.streak) day streak").foregroundStyle(Color.ink) }
                    .font(.bookSans(BookSize.caption, .semibold)).padding(.horizontal, 12).padding(.vertical, 8)
                    .glassSurface(Capsule(), tint: .white.opacity(0.35), taps: false)
            }
            Text(s.dragon.name).font(.bookSerif(46, .heavy)).kerning(-1.2).foregroundStyle(Color.ink)
                .lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                #if DEBUG
                .contentShape(Rectangle()).onLongPressGesture { showTests = true }
                #endif
            Text("“\(taunt)”").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.onSky)
                .fixedSize(horizontal: false, vertical: true).contentTransition(.opacity).animation(.easeOut(duration: 0.2), value: pokes)
        }
    }

    private var taunt: String {
        if pokes > 0 { return Self.pokeLines[(pokes - 1) % Self.pokeLines.count] }
        if let line = s.log.first, line.hasPrefix("💀") { return GameRules.healTaunts[1] }
        return s.dragon.taunt
    }

    private static let pokeLines = ["Hey! That tickles.", "Poking me won't help. Not scrolling will.", "Bored, little wizard? I know an app."]

    // MARK: Health
    private var health: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(hp.formatted()).font(.bookSerif(BookSize.number)).foregroundStyle(Color.fire).monospacedDigit()
                    .contentTransition(still ? .identity : .numericText(value: Double(hp))).animation(.easeOut(duration: 0.8), value: hp)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                Text("of \(s.dragon.hp.formatted()) HP left").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted)
            }
            BookBar(value: Double(hp) / Double(s.dragon.hp), height: 14)
        }
        .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 16)
        .glassSurface(RoundedRectangle(cornerRadius: LookShape.card, style: .continuous), tint: Color(hex: 0xFFFDF9, alpha: 0.78), taps: false)
        .shadow(color: Color(hex: 0x2A1608, alpha: 0.16), radius: 16, y: 9)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(s.dragon.name) has \(hp) of \(s.dragon.hp) HP left")
    }

    // MARK: The day, in words
    private var day: [BookProse.Part] {
        typealias P = BookProse.Part
        let sealed = game.sealStatus == .working ? "Your seal is holding. " : ""   // only when iOS confirms it
        let broken = game.spells.filter { s.today[$0.id]?.broken == true }
        let breaks = BookText.count(s.breaksToday, "break")
        var out: [P]
        switch nothingPicked ? nil : game.todayStatus {
        case nil:
            return [P("Choose the apps that feed \(s.dragon.name) and the fight begins.")]
        case 2:
            out = [P(sealed + "No breaks yet, so tonight's hit is worth "), P(BookText.times(GameRules.cleanDayMultiplier), .you), P(".")]
        case 1:
            out = [P("You took \(breaks) today, \(BookText.count(s.breakMinutesToday, "minute")) in all. Nothing is broken, so tonight's hit counts "), P("×1.0", .you), P(".")]
        default:
            let what = broken.isEmpty ? "A spell you removed" : broken.count == 1 ? BookText.plain(broken[0].name) : "\(broken.count) spells"
            out = [P("\(what) broke today. ")]
            out.append(P(broken.count == game.spells.count ? "Nothing will strike tonight, but tomorrow is a clean page." : "The spells you kept still strike tonight at "))
            if broken.count != game.spells.count { out += [P("×1.0", .you), P(".")] }
            out.append(P(s.breaksToday == 0 ? " You took no breaks." : " You took \(breaks)."))
        }
        out += [P(" You have "), P("\(s.playerHP)", .you), P(" of \(GameRules.playerMaxHP) HP.")]
        return out
    }

    // MARK: Sealed today
    private var sealed: some View {
        BookSection(title: "Sealed today") {
            Button(game.spells.isEmpty ? "Set up" : "Edit") { tab = .spells }.buttonStyle(BookLinkStyle(side: .trailing)).frame(height: 24)
                .accessibilityLabel(game.spells.isEmpty ? "Set up your spells" : "Edit your spells")
        } content: {
            if game.spells.isEmpty {
                Text("Pick the apps that feed your dragon to start the fight.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted)
            }
            VStack(spacing: 0) {
                ForEach(Array(game.spells.enumerated()), id: \.element.id) { i, sp in
                    if i > 0 { BookLine() }
                    BookTodayRow(spell: sp, day: s.today[sp.id] ?? SpellDay())
                }
            }
        }
    }

    // MARK: A hit lands
    private func react(_ old: Beat, _ new: Beat) {
        guard old.stage == new.stage, old.hp != new.hp else { return }   // a new dragon is not a heal
        let h = BookHit(amount: abs(old.hp - new.hp), heal: new.hp > old.hp)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.55)) { hit = h; struck = !h.heal && !still }
        if !h.heal && !still { shake = 0; withAnimation(.linear(duration: 0.4)) { shake = 1 } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { withAnimation(.spring(duration: 0.4)) { struck = false } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { if hit?.id == h.id { withAnimation(.easeOut(duration: 0.35)) { hit = nil } } }
    }
}

/// One spell today: icon, name, use, status.
struct BookTodayRow: View {
    @EnvironmentObject var game: GameModel
    var spell: Spell
    var day: SpellDay
    var body: some View {
        HStack(spacing: 14) {
            MiniTome(spell: spell)
            VStack(alignment: .leading, spacing: 4) {
                Text(BookText.plain(spell.name)).font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.ink).lineLimit(1)
                Text(detail).font(.bookSans(BookSize.caption)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                if spell.limitMinutes > 0 && !spell.isCurfew {
                    BookBar(value: Double(day.usedMinutes) / Double(spell.limitMinutes), color: day.broken ? .fire : .you, height: 7)
                }
            }
            Spacer(minLength: 4)
            Text(status.0).font(.bookSans(BookSize.caption, .semibold)).foregroundStyle(status.1)
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
    private var detail: String {
        spell.isCurfew ? "Sealed \(spell.bedtime)" : spell.limitMinutes == 0 ? (spell.isMain ? "All day. Breaks need a challenge." : "Locked all day") : "\(day.usedMinutes)+ of \(spell.limitMinutes) min"
    }
    private var status: (String, Color) {
        if day.broken { return ("Broken", .fire) }
        if spell.isEmpty { return ("No apps yet", .muted) }
        if !game.authorized { return ("Not sealed", .ink) }
        if game.breakEnds != nil { return ("On a break", .you) }
        if game.sealStatus == .broken && spell.limitMinutes == 0 && !spell.isCurfew { return ("Not sealed", .ink) }
        if spell.isCurfew { return Monitoring.inCurfew(spell) ? ("Sealed now", .you) : ("Holding", .good) }
        let left = spell.limitMinutes - day.usedMinutes
        if spell.limitMinutes > 0 && left <= 5 { return ("\(max(left, 0)) min left", .fire) }
        return ("Holding", .good)
    }
}
