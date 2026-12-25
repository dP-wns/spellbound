import SwiftUI

/// Text that is written letter by letter. The page layout never moves.
struct BookWritten: View {
    var text: String
    var shown: Int
    var body: some View {
        let n = min(max(shown, 0), text.count)
        var a = AttributedString(String(text.prefix(n)))
        var rest = AttributedString(String(text.dropFirst(n)))
        rest.foregroundColor = .clear
        a += rest
        return Text(a).fixedSize(horizontal: false, vertical: true).accessibilityLabel(text)
    }
}

/// Midnight: yesterday's page writes itself. Continue turns it.
struct BookResultView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @Environment(\.accessibilityReduceMotion) private var still
    @AppStorage("arena") private var arena = ArenaTheme.volcano.rawValue
    @State private var shown = 0
    @State private var landed = false
    @State private var turn = 0.0
    @State private var leaving = false

    private var r: DayResult { game.state.lastResult ?? DayResult(day: "") }
    private var foe: DragonInfo { GameRules.dragon(r.clearedStage ?? game.state.stage) }

    private var mood: String {
        r.clearedStage != nil ? "\(foe.name) is defeated!" : r.combo ? "Strong day, wizard." : r.damage > 0 ? "Not bad, wizard." : "The dragon ate well."
    }
    /// The story of the day, only from saved numbers.
    private var story: String {
        var t = r.total == 0 ? "No spells were cast." : "You kept \(r.kept) of \(BookText.count(r.total, "spell"))."
        if r.accessOff == true { return t + " Screen Time access was off, so nothing was sealed. Turn it on and today counts again." }
        if r.breaks > 0 { t += " You took \(BookText.count(r.breaks, "break")), \(BookText.count(r.breakMinutes, "minute")) in all." }
        else if r.total > 0 && r.combo { t += " You took no breaks, so the clean-day bonus made your hit \(BookText.times(GameRules.cleanDayMultiplier))." }
        if r.damage == 0 { t += " Nothing struck last night. Today is a clean page." }
        return t
    }

    var body: some View {
        page
            .overlay(alignment: .trailing) { LinearGradient(colors: [.clear, .black.opacity(0.22)], startPoint: .leading, endPoint: .trailing).frame(width: turn > 0 ? 40 : 0).ignoresSafeArea() }
            .rotation3DEffect(.degrees(still ? 0 : -92 * turn), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.45)
            .opacity(still ? 1 - turn : 1)
            .fontDesign(nil)
            .presentationBackground(.clear)   // today's page is already underneath
            .task { await write() }
            #if DEBUG
            .onAppear { if UserDefaults.standard.string(forKey: "bookOpen") == "turn" { DispatchQueue.main.asyncAfter(deadline: .now() + 4) { leave() } } }
            #endif
            .sensoryFeedback(.impact(weight: .heavy), trigger: landed)
    }

    /// A win shows the beaten dragon's own colors. Any other night is your battlefield.
    private var world: ArenaTheme { ArenaTheme(rawValue: arena) ?? .volcano }
    private var page: some View {
        VStack(spacing: 0) {
            WorldPage(sky: r.clearedStage.map { Place.dragon($0).sky } ?? BookScene.sky(world), ground: r.clearedStage == nil ? 26 : 16, dock: false) {
                BookWritten(text: mood, shown: shown).font(.bookSerif(40, .heavy)).kerning(-1).lineSpacing(-4).foregroundStyle(Color.ink).padding(.top, 14).accessibilityAddTraits(.isHeader)
                Text(r.day.isEmpty ? "Last night" : BookText.date(r.day)).font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.onSky).padding(.top, 4)
                if let c = r.clearedStage {
                    StampLanding { DragonStamp(stage: c, caption: foe.name, number: "No. \(c)", width: fit(178, 140)) }.frame(maxWidth: .infinity).padding(.top, 18).padding(.bottom, 4)
                } else { picture.padding(.top, 14) }
            } scene: {
                if let c = r.clearedStage { PaperHills(place: .dragon(c), rise: 160).frame(height: 190 + 160) } else { BookScene(theme: world, open: true).frame(height: fit(320, 246)) }
            } content: {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text((landed ? r.damage : 0).formatted()).font(.bookSerif(BookSize.number, .heavy)).foregroundStyle(r.damage > 0 ? Color.fire : Color.muted).monospacedDigit()
                        .contentTransition(still ? .identity : .numericText(value: Double(r.damage)))
                    Text("damage dealt").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted)
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("\(r.damage) damage dealt")
                .padding(.top, -8)
                BookWritten(text: story, shown: shown - mood.count).font(.bookSans(18, .medium)).foregroundStyle(Color.ink).lineSpacing(4)
                if let m = r.milestone { milestone(m).padding(.top, 18) }
                VStack(spacing: 11) {
                    BookLeader(label: "Spells kept", value: "\(r.kept) of \(r.total)")
                    BookLeader(label: "Clean-day bonus", value: r.combo ? BookText.times(GameRules.cleanDayMultiplier) : "none")
                    BookLeader(label: "Reward", value: "+\(r.gold.formatted()) gold, +\(r.xp.formatted()) XP")
                }
                .padding(.top, 22)
                .opacity(shown >= mood.count + story.count ? 1 : 0).animation(.easeOut(duration: 0.4), value: shown >= mood.count + story.count)
            }
            .simultaneousGesture(TapGesture().onEnded { finishWriting() })
            Button("Continue") { leave() }.buttonStyle(ChunkyButton()).padding(.horizontal, BookPage.margin).padding(.bottom, 18).padding(.top, 8)
        }
        .background(Color.sheet)
    }

    private var picture: some View {
        BookDragon(stage: foe.stage, width: BookDragon.fit(foe.stage, width: 250, height: fit(206, 138)))
            .rotationEffect(.degrees(landed && r.damage > 0 ? 7 : 0), anchor: .bottom)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .overlay(alignment: .topLeading) {
                if r.damage > 0 {
                    BookHitBlot(hit: BookHit(amount: r.damage, heal: false)).scaleEffect(landed ? 0.95 : 0.2).opacity(landed ? 1 : 0).offset(x: -8, y: 30).accessibilityHidden(true)
                }
            }
    }

    private func milestone(_ m: Int) -> some View {
        HStack(spacing: 14) {
            BookDayMark(status: 2, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(m) days in a row").font(.bookSerif(BookSize.lead)).foregroundStyle(Color.ink)
                Text("A milestone. \(r.milestoneGold) bonus gold.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func write() async {
        let all = mood.count + story.count
        guard !still && !UIAccessibility.isVoiceOverRunning else { shown = all; landed = true; return }
        try? await Task.sleep(for: .seconds(0.35))
        while shown < all && !Task.isCancelled {
            shown += 1
            if shown == mood.count { land(); try? await Task.sleep(for: .seconds(0.5)) }
            try? await Task.sleep(for: .milliseconds(24))
        }
    }
    private func land() { withAnimation(.spring(response: 0.4, dampingFraction: 0.55)) { landed = true } }
    private func finishWriting() { if !landed { land() }; shown = mood.count + story.count }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        game.markResultSeen()
        withAnimation(.easeIn(duration: still ? 0.25 : 0.6)) { turn = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + (still ? 0.27 : 0.62)) {
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { router.route = nil }
            if game.state.newDragonStage != nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { router.route = .newDragon }
            }
        }
    }
}

/// The first page of a new chapter.
struct BookNewDragonView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var arrived = false

    var body: some View {
        let s = game.state, d = s.dragon
        VStack(spacing: 0) {
            WorldPage(sky: Place.dragon(s.stage).sky, ground: 20, dock: false) {
                VStack(spacing: 0) {
                    Text("Meet \(d.name)").font(.bookSerif(44, .heavy)).kerning(-1.3).lineSpacing(-5).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                        .minimumScaleFactor(0.6).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                    Text("\(BookBestiary.kind(d)) of chapter \(s.stage)").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.onSky).padding(.top, 4)
                    BookDragon(stage: s.stage, width: BookDragon.fit(s.stage, width: 330, height: fit(316, 218)))
                        .scaleEffect(arrived || still ? 1 : 0.35, anchor: .bottom).opacity(arrived || still ? 1 : 0).padding(.top, fit(26, 14))
                }
                .frame(maxWidth: .infinity).padding(.top, fit(26, 6))
            } scene: {
                PaperHills(place: .dragon(s.stage), rise: 170).frame(height: fit(210, 150) + 170)
            } content: {
                Text("“\(d.taunt)”").font(.bookSerif(24)).foregroundStyle(Color.ink).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 11) {
                    BookLeader(label: "Strength", value: "\(d.hp.formatted()) HP", valueColor: .fire)
                    BookLeader(label: "Reward", value: "\((d.hp / 6).formatted()) gold")
                }
                .padding(.top, 18)
            }
            Button("Begin chapter \(s.stage)") { game.dismissNewDragon(); router.route = nil }
                .buttonStyle(ChunkyButton()).padding(.horizontal, BookPage.margin).padding(.bottom, 18).padding(.top, 8)
        }
        .fontDesign(nil)
        .background(Color.sheet)
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.55).delay(0.3)) { arrived = true } }
        .sensoryFeedback(.impact(weight: .heavy), trigger: arrived)
    }
}
