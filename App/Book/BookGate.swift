import SwiftUI

/// The page turns to night and the dragon climbs out of its picture.
struct BookGateView: View {
    @EnvironmentObject var game: GameModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var still
    var spellID: UUID?
    @State private var challenge: ChallengeKind?
    @State private var pickingBreak = false
    @State private var outcome: Outcome?
    @State private var out = false      // the dragon is out of its frame
    @State private var opponent: (stage: Int, name: String)?   // the dragon you met, even if this hit defeats it

    private enum Outcome: Equatable { case walked(Int), locked, onBreak(Int), refused }
    /// Free players cannot take the last HP of the last free dragon, so a hit does nothing here.
    private var proLock: Bool { !s.isPro && s.stage >= GameRules.freeStageCap && s.bossHP <= 1 }
    private var s: GameState { game.state }

    var body: some View {
        ZStack {
            Air(night: true)
            if let o = outcome { ending(o).transition(.opacity) } else { gate.transition(.opacity) }
        }
        .fontDesign(nil)
        .preferredColorScheme(.dark)
        .onAppear {
            UserDefaults.standard.set(true, forKey: "triedGate")
            if opponent == nil { opponent = (s.stage, s.dragon.name) }
            #if DEBUG
            switch UserDefaults.standard.string(forKey: "bookOpen") {
            case "picker": pickingBreak = true
            case "breathe": challenge = .breathe
            case "type": challenge = .type
            case "walked": outcome = .walked(GameRules.walkAwayDamage)
            case "locked": outcome = .locked
            case "nohits": outcome = .walked(0)
            case "onbreak": outcome = .onBreak(10)
            case "refused": outcome = .refused
            default: break
            }
            #endif
            if still { out = true } else { withAnimation(.spring(response: 0.6, dampingFraction: 0.58).delay(0.25)) { out = true } }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: out)
        .sensoryFeedback(trigger: outcome) { _, o in o == .refused ? .error : o == nil ? nil : .success }
        .fullScreenCover(item: $challenge) { k in
            ChallengeView(kind: k) { won in
                challenge = nil
                if won { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { pickingBreak = true } }
                else { walk() }
            }
        }
        .sheet(isPresented: $pickingBreak) { breakPicker }
    }

    private func walk() {
        let locked = proLock, dealt = game.walkAway()
        withAnimation(.easeOut(duration: 0.3)) { outcome = locked ? .locked : .walked(dealt) }
    }

    // MARK: The gate
    private var gate: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Color.clear.frame(width: 44, height: 44)
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill").font(.system(size: 12, weight: .bold))
                    Text("Sealed").font(.bookSans(BookSize.body, .semibold))
                    ForEach(Array(game.foodList.applicationTokens.prefix(4)), id: \.self) { t in
                        Label(t).labelStyle(.iconOnly).frame(width: 26, height: 26)
                    }
                }
                .foregroundStyle(BookInk.cream).padding(.horizontal, 16).frame(minHeight: 40).glassSurface(Capsule(), taps: false)
                Spacer(minLength: 0)
                BookCloseButton(color: BookInk.cream) { dismiss() }
            }
            BookGatePicture(stage: s.stage, out: out).padding(.top, 6)
            Text("“Just one more? Go on. I'm sooo hungry, little wizard.”")
                .font(.bookSerif(BookSize.lead)).foregroundStyle(BookInk.cream).multilineTextAlignment(.center).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 16)
            VStack(spacing: 8) {
                BookBar(value: Double(max(s.bossHP, 0)) / Double(s.dragon.hp), ink: BookInk.cream, height: 9)
                Text("\(s.dragon.name), \(max(s.bossHP, 0).formatted()) of \(s.dragon.hp.formatted()) HP").font(.bookSans(BookSize.caption)).foregroundStyle(BookInk.creamQuiet)
            }
            .accessibilityElement(children: .combine)
            .padding(.top, 18)
            Button { walk() } label: {
                VStack(spacing: 2) {
                    Text("Walk away").font(.bookSerif(BookSize.lead))
                    if game.freeHitsLeft > 0 && !proLock { Text("and hit it for \(GameRules.walkAwayDamage)").font(.bookSans(BookSize.caption)) }
                }
            }
            .buttonStyle(ChunkyButton.bookNight).padding(.top, 20)
            Button { challenge = ChallengeKind.pick() } label: {
                Text("Take a break").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(BookInk.cream).frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Capsule()).glassSurface(Capsule())
            }
            .buttonStyle(.press).padding(.top, 12).padding(.bottom, 12)
            Text(facts).font(.bookSans(BookSize.caption)).foregroundStyle(BookInk.creamQuiet).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, BookPage.margin).padding(.bottom, 6)
    }
    private var facts: String {
        let hits = game.freeHitsLeft > 0 ? "\(BookText.count(game.freeHitsLeft, "free hit")) left" : "no free hits left"
        let cost = s.breaksToday == 0 ? "A break heals the dragon and ends your clean day." : "Every break heals the dragon."
        return "\(cost)\n\(BookText.count(s.breaksToday, "break")) today, \(hits), \(s.streak) day streak."
    }

    // MARK: How long?
    private var breakPicker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Challenge beaten").font(.bookSerif(BookSize.title)).foregroundStyle(BookInk.cream).minimumScaleFactor(0.7).lineLimit(1).frame(maxWidth: .infinity)
                Text("How long do you need? Shorter breaks heal the dragon less.").font(.bookSans(BookSize.body)).foregroundStyle(BookInk.creamQuiet)
                    .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 6).padding(.bottom, 18)
                ForEach(GameRules.breakOptions, id: \.self) { m in
                    Button { take(m) } label: {
                        PeekRow(title: "\(m) minutes", note: "The dragon heals \(GameRules.breakHeal(m))", critter: m <= 5 ? Critter(.round, .sleepy, Critter.green) : m <= 10 ? Critter(.flame, .awake, Critter.gold) : Critter(.wide, .greedy, Critter.red), night: true)
                    }
                    .buttonStyle(PressCard()).padding(.bottom, 10)
                    .accessibilityLabel("\(m) minutes. The dragon heals \(GameRules.breakHeal(m)) HP")
                }
                Button("Never mind, I'll walk away") { pickingBreak = false; walk() }
                    .buttonStyle(BookLinkStyle(color: BookInk.cream)).frame(maxWidth: .infinity).padding(.top, 10)
            }
            .padding(BookPage.margin).padding(.top, 10)
        }
        .scrollBounceBehavior(.basedOnSize).fontDesign(nil)
        .background(Air(night: true))
        .presentationDetents([.height(ts(500)), .large]).presentationBackground(BookInk.night)
        .preferredColorScheme(.dark)
    }
    private func take(_ m: Int) {
        let ok = game.takeBreak(m)
        pickingBreak = false
        withAnimation(.easeOut(duration: 0.3)) { outcome = ok ? .onBreak(m) : .refused }
    }

    // MARK: How it ended
    private func ending(_ o: Outcome) -> some View {
        let foe = opponent ?? (s.stage, s.dragon.name)
        var title = "", text = "", button = "Back to battle"
        switch o {
        case .walked(let n):
            title = "The gate held"
            text = n > 0 ? "\(foe.name) took \(n) damage. You didn't even blink." : "Today's free hits are used up, but \(foe.name) goes hungry and your seal holds."
        case .locked:
            title = "The gate held"
            text = "\(foe.name) holds on at 1 HP. Go Pro to land the final blow."
        case .onBreak(let m):
            title = "Break started"; button = "Go"
            text = "Your apps are open for \(m) minutes. Then they seal again on their own."
        case .refused:
            title = "The break didn't start"; button = "Try again"
            text = "Your iPhone refused the timer. Your apps are still sealed and the dragon did not heal."
        }
        return ZStack {
            if case .onBreak = o { BookBurn() }
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                ZStack {
                    if case .onBreak = o { BookSeal(phase: .open, size: 130).padding(.vertical, 30) }
                    else { BookDragon(stage: foe.stage, width: 260).rotationEffect(.degrees(o == .walked(GameRules.walkAwayDamage) ? 8 : 0), anchor: .bottom) }
                    if case .walked(let n) = o, n > 0 { BookLanding(hit: BookHit(amount: n, heal: false)).offset(x: -92, y: -118) }
                }
                Text(title).font(.bookSerif(BookSize.title)).foregroundStyle(BookInk.cream).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 26).accessibilityAddTraits(.isHeader)
                Text(text).font(.bookSans(BookSize.body)).foregroundStyle(BookInk.creamQuiet).multilineTextAlignment(.center).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 10)
                Spacer(minLength: 0)
                Button(button) { if o == .refused { withAnimation { outcome = nil }; pickingBreak = true } else { dismiss() } }.buttonStyle(ChunkyButton.bookNight)
                if o == .refused { Button("Leave it sealed") { dismiss() }.buttonStyle(BookLinkStyle(color: BookInk.cream)).padding(.top, 10) }
            }
            .padding(.horizontal, BookPage.margin).padding(.bottom, 18)
        }
    }
}

/// A blot that lands instead of just being there.
struct BookLanding: View {
    var hit: BookHit
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var landed = false
    var body: some View {
        BookHitBlot(hit: hit, ink: .brand)
            .scaleEffect(landed || still ? 1 : 0.2).opacity(landed || still ? 1 : 0)
            .onAppear { withAnimation(.spring(response: 0.32, dampingFraction: 0.5).delay(0.15)) { landed = true } }
    }
}

/// The dragon's breath eats into the top of the page.
struct BookBurn: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var down = false
    var body: some View {
        ZStack(alignment: .top) {
            BookBurntEdge().fill(Color.fire).frame(height: 218)
            BookBurntEdge().fill(Color.goldLeaf).frame(height: 208)
            BookBurntEdge().fill(Color(hex: 0x0D0A18)).frame(height: 200)
        }
        .offset(y: down || still ? 0 : -230)
        .frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea()
        .onAppear { withAnimation(.easeOut(duration: 1.2)) { down = true } }
        .accessibilityHidden(true)
    }
}
