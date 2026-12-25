import SwiftUI

/// About the author: you, your rank, the ledger, the bestiary and the settings.
struct BookMeView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var store: StoreManager
    @EnvironmentObject var router: Router
    @AppStorage("wizardName") private var name = "NightOwl"
    @FocusState private var naming: Bool
    @State private var showMap = false
    @State private var reading: DragonInfo?
    private var s: GameState { game.state }

    var body: some View {
        WorldPage(sky: Place.peach.sky, ground: 6) {
            portrait
        } scene: {
            PaperHills(place: .peach.with(TextScale.level == 2 ? .none : .village), rise: 130, size: fit(100, 64) / 100).frame(height: 268 + 130)
        } content: {
            rank.padding(.top, -14)
            BookSection(title: "Damage by day", trailing: { EmptyView() }) { BookWeekChart(history: s.history) }
            BookTimeWonCard()
            ledger
            BookSection(title: "Bestiary") { Text("\(min(s.stage, 10)) of 10 met") } content: {
                if s.victories.isEmpty {
                    Text("Your first defeated dragon will be written here.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                }
                BookBestiary(state: s) { reading = $0 }
                Button("Unfold the world map") { showMap = true }.buttonStyle(DarkButton())
            }
            BookSection("Text size") { sizes }
            settings
        }
        #if DEBUG
        .onAppear { if UserDefaults.standard.string(forKey: "bookOpen") == "dragon" { reading = game.state.dragon } }
        #endif
        .sheet(isPresented: $showMap) { BookMapView().environmentObject(game) }
        .sheet(item: $reading) { d in BookDragonPage(dragon: d, chapter: d.stage).environmentObject(game) }
    }

    // MARK: You
    private var portrait: some View {
        HStack(alignment: .bottom, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                TextField("Wizard name", text: $name).font(.bookSerif(40, .heavy)).kerning(-1).foregroundStyle(Color.ink).minimumScaleFactor(0.5)
                    .focused($naming).submitLabel(.done).autocorrectionDisabled().frame(minHeight: 44).accessibilityLabel("Wizard name")
                if naming { Button("Done") { naming = false }.buttonStyle(.bookLink) }
                Text("\(game.rankName), level \(1 + s.xp / 500), chapter \(s.stage)").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.onSky).fixedSize(horizontal: false, vertical: true)
                BookBar(value: Double(s.xp % 500) / 500, color: .you, height: 11)
                Text("\(s.xp % 500) of 500 XP to the next level").font(.bookSans(BookSize.caption, .semibold)).foregroundStyle(Color.onSky)
            }
            .padding(.bottom, 26)
            wizardImage().resizable().scaledToFit().frame(height: fit(208, 176)).shadow(color: Color(hex: 0x2A1608, alpha: 0.3), radius: 9, y: 7).offset(y: 12).accessibilityLabel("Your wizard")
        }
        .padding(.top, 8)
    }

    // MARK: Rank: a line you walk, never backwards
    private var rank: some View {
        let ranks = GameRules.ranks, cur = game.rankIndex, kept = s.keptDays
        return BookSection("Your rank", note: BookText.count(kept, "kept day")) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(ranks.indices, id: \.self) { i in
                    VStack(spacing: 8) {
                        ZStack {
                            HStack(spacing: 0) {
                                Rectangle().fill(i == 0 ? .clear : i <= cur ? Color.you : Color.ink.opacity(0.3)).frame(height: 2)
                                Rectangle().fill(i == ranks.count - 1 ? .clear : i < cur ? Color.you : Color.ink.opacity(0.3)).frame(height: 2)
                            }
                            Circle().fill(i <= cur ? Color.you : Color.disabled).lit(Circle(), 0.8).shadow(color: i == cur ? Color.brandEdge.opacity(0.4) : Color.cardShadow, radius: 5, y: 3).frame(width: i == cur ? 36 : 20)
                            if i == cur { FourStar().fill(BookInk.cream).frame(width: 18, height: 18) }
                        }
                        .frame(height: 36)
                        Text(ranks[i].name).font(.bookSans(BookSize.caption, i == cur ? .bold : .regular)).foregroundStyle(i <= cur ? Color.ink : Color.muted).lineLimit(1).minimumScaleFactor(0.7)
                        Text(ranks[i].days == 0 ? "start" : "\(ranks[i].days) days").font(.bookSans(BookSize.caption)).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(ranks[i].name), \(ranks[i].days) kept days\(i == cur ? ", your rank" : i < cur ? ", reached" : "")")
                }
            }
            Text(cur + 1 < ranks.count ? "\(ranks[cur + 1].name) in \(BookText.count(ranks[cur + 1].days - kept, "more kept day")). Ranks are never lost."
                                       : "You reached the top. The dragons fear your name.")
                .font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Numbers
    private var ledger: some View {
        BookSection("Ledger") {
            VStack(spacing: 12) {
                BookLeader(label: "Streak", value: "\(s.streak), best \(s.bestStreak)")
                BookLeader(label: "Dragons defeated", value: "\(s.stage - 1)")
                BookLeader(label: "Damage this week", value: s.weekDamage.formatted())
                BookLeader(label: "Damage of all time", value: s.totalDamage.formatted())
                BookLeader(label: "Gold", value: s.gold.formatted())
                BookLeader(label: "XP", value: s.xp.formatted())
            }
        }
    }

    // MARK: Settings
    @AppStorage("textSize") private var level = 0
    private var sizes: some View {
        HStack(spacing: 0) {
            ForEach(TextScale.names.indices, id: \.self) { i in
                Button { level = i } label: {
                    VStack(spacing: 4) {
                        Text("Aa").font(AppFont.title([16, 20, 25][i], .bold)).frame(height: 30)
                        Text(TextScale.names[i]).font(.bookSans(BookSize.caption, level == i ? .bold : .regular)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(Color.brand).frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background { if level == i { RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white).shadow(color: .cardShadow, radius: 7, y: 4) } }.contentShape(Rectangle())
                }
                .buttonStyle(.press).accessibilityAddTraits(level == i ? .isSelected : [])
            }
        }
        .padding(4).background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.ink.opacity(0.06).shadow(.inner(color: .black.opacity(0.14), radius: 3, y: 1))))
        .sensoryFeedback(.selection, trigger: level)
    }
    private var settings: some View {
        BookSection("Settings") {
            VStack(spacing: 0) {
                row(s.isPro ? "Spellbound Pro" : "Get Spellbound Pro", s.isPro ? "Manage" : "Free plan") { if s.isPro { router.manageSubscription() } else { router.route = .paywall } }
                row("Restore purchases", store.busy ? "Checking…" : "") { Task { await store.restore() } }
                row("Screen Time access", game.authorized ? "Connected" : "Off") { Task { await game.requestAccess() } }
                row("Notifications", "Open Settings") { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } }
                SetupSettings().mask { Rectangle().padding(.horizontal, 14) }.padding(.horizontal, -14)   // its rows bring their own side padding
                #if DEBUG
                row("Test Pro", s.isPro ? "On" : "Off") { store.setTestPro(!s.isPro) }
                #endif
            }
            Text("Your data stays on this iPhone. Spellbound never sees what you watch.").font(.bookSans(BookSize.caption)).foregroundStyle(Color.muted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
        }
    }
    private func row(_ t: String, _ v: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: 10) {
                Text(t).font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.ink)
                Spacer(minLength: 0)
                Text(v).font(.bookSans(BookSize.body)).foregroundStyle(Color.muted)
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.muted)
            }
            .frame(minHeight: 50).contentShape(Rectangle())
        }
        .buttonStyle(.press).overlay(alignment: .bottom) { BookLine() }
    }
}

/// Damage per day in ink, with earlier weeks one tap away.
struct BookWeekChart: View {
    var history: [String: DayLog]
    @State private var back = 0
    private let cal = Calendar.current

    var body: some View {
        let days = (0..<7).map { cal.date(byAdding: .day, value: $0 - 6 - back * 7, to: cal.startOfDay(for: .now))! }
        let logs = days.map { history[GameRules.dayKey($0)] }
        let top = max(logs.map { $0?.damage ?? 0 }.max() ?? 0, 1)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 0) {
                arrow("Earlier week", left: true) { back += 1 }.disabled(back >= 16)
                Spacer(minLength: 0)
                Text("\(days[0].formatted(.dateTime.month(.abbreviated).day())) to \(days[6].formatted(.dateTime.month(.abbreviated).day()))").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.ink)
                Spacer(minLength: 0)
                arrow("Later week", left: false) { back -= 1 }.disabled(back == 0).opacity(back == 0 ? 0.3 : 1)
            }
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(days.indices, id: \.self) { i in
                    let today = cal.isDateInToday(days[i]), v = logs[i]?.damage ?? 0
                    VStack(spacing: 6) {
                        Text(v > 0 ? v.formatted() : " ").font(.bookSans(BookSize.caption)).foregroundStyle(Color.ink).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                        UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 4, bottomTrailingRadius: 4, topTrailingRadius: 9, style: .continuous).fill(logs[i]?.status == 2 ? Color.goldLeaf : Color(hex: 0xBDB3C9)).lit(UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 4, bottomTrailingRadius: 4, topTrailingRadius: 9, style: .continuous)).shadow(color: .cardShadow, radius: 5, y: 3)
                            .frame(height: max(2, 110 * CGFloat(v) / CGFloat(top)))
                        Text(today ? "Today" : days[i].formatted(.dateTime.weekday(.abbreviated))).font(.bookSans(BookSize.caption, today ? .bold : .regular))
                            .foregroundStyle(today ? Color.you : Color.muted).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(days[i].formatted(.dateTime.weekday(.wide))): \(v) damage\(logs[i]?.status == 2 ? ", clean day" : "")")
                }
            }
            .frame(height: 110 + ts(50), alignment: .bottom)
            Text(note(logs)).font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
        }
    }
    private func note(_ logs: [DayLog?]) -> String {
        let all = logs.reduce(0) { $0 + ($1?.damage ?? 0) }, clean = logs.filter { $0?.status == 2 }.count
        let base = all == 0 ? "Nothing written yet." : "\(all.formatted()) damage in all, best day \((logs.compactMap { $0?.damage }.max() ?? 0).formatted()). \(BookText.count(clean, "clean day")), in gold."
        return back == 0 ? base + " Today is counted at midnight." : base
    }
    private func arrow(_ label: String, left: Bool, _ tap: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { tap() } } label: {
            Path { p in p.move(to: CGPoint(x: left ? 8 : 0, y: 0)); p.addLine(to: CGPoint(x: left ? 0 : 8, y: 8)); p.addLine(to: CGPoint(x: left ? 8 : 0, y: 16)) }
                .stroke(Color.brand, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)).frame(width: 8, height: 16)
                .frame(width: 44, height: 44, alignment: left ? .leading : .trailing).contentShape(Rectangle())
        }
        .buttonStyle(.press).accessibilityLabel(label)
    }
}

/// Every dragon, three to a row. The ones you have not met are shadows.
struct BookBestiary: View {
    var state: GameState
    var open: (DragonInfo) -> Void
    static func kind(_ d: DragonInfo) -> String {
        ["baby": "Hatchling", "young": "Young dragon", "elder": "Elder dragon", "boss": "World boss"][d.tier] ?? d.tier.capitalized
    }
    /// After chapter 10 the same dragons come back for another round.
    private var here: Int { (state.stage - 1) % 10 + 1 }
    private func beaten(_ d: DragonInfo) -> Bool { state.stage > 10 || d.stage < here }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: 3), spacing: 20) {
            ForEach(GameRules.dragons, id: \.stage) { d in
                let now = d.stage == here, met = now || beaten(d)
                Button { open(d) } label: {
                    VStack(spacing: 7) {
                        if met && !now {
                            DragonStamp(stage: d.stage, caption: d.name, number: "No. \(d.stage)", width: 104).rotationEffect(.degrees([-2.5, 1.8, -1][d.stage % 3]))
                        } else {
                            ZStack {
                                StampEdge().fill(now ? Color(hex: 0xFFF6E4) : Color.ink.opacity(0.05))
                                if now { dragonImage(d.stage).resizable().scaledToFit().padding(9) } else { BookSilhouette(stage: d.stage).padding(14).opacity(0.7) }
                            }
                            .frame(width: 104, height: 117)
                            .shadow(color: now ? .cardShadow : .clear, radius: 7, y: 5)
                        }
                        if !met || now { Text(met ? d.name : "Not met").font(.bookSerif(BookSize.caption)).foregroundStyle(met ? Color.ink : Color.muted).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true) }
                        Text(line(d)).font(.bookSans(BookSize.caption)).foregroundStyle(Color.muted).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
                .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
                .accessibilityLabel("\(met ? d.name : "Dragon \(d.stage), not met yet"). \(line(d))")
            }
        }
        .padding(.top, 4)
    }
    private func line(_ d: DragonInfo) -> String {
        if d.stage == here { return "fighting now" }
        if let v = state.victories.last(where: { ($0.stage - 1) % 10 + 1 == d.stage }) { return "beaten in \(BookText.count(v.days, "day"))" }
        return beaten(d) ? "beaten" : "chapter \(d.stage)"
    }
}
