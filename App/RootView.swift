import SwiftUI

enum Tab: Hashable { case spells, clan, battle, ranks, me }

struct RootView: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @EnvironmentObject var store: StoreManager
    @Environment(\.scenePhase) private var phase
    @AppStorage("onboarded") private var onboarded = false
    @State private var tab: Tab = .battle
    @AppStorage("textSize") private var textSize = 0
    @State private var gateComing = false
    /// A new number gives the gate a fresh start, so an old ending never shows.
    @State private var gateNumber = 0
    /// Changing this rebuilds the tabs, which closes any sheet left open in them.
    @State private var sheetReset = 0

    var body: some View {
        ZStack {
            Air()
            if onboarded {
                ZStack(alignment: .bottom) {
                    Group {
                        switch tab {
                        case .battle: BookBattleView(tab: $tab)
                        case .spells: BookSpellsView()
                        case .clan: ClanView()
                        case .ranks: RanksView()
                        case .me: BookMeView()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    BookDock(tab: $tab, bossFraction: bossFraction)
                }
                .id("\(textSize)-\(sheetReset)")
            } else {
                WelcomeView { sealed in
                    onboarded = true
                    UserDefaults.standard.set(0, forKey: "setupStep")
                    tab = .battle
                    if sealed { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { router.route = .paywall } }
                }
            }
        }
        .onChange(of: phase) { _, p in
            if p == .active { game.reload(); game.markOpened(); openFromShield(); showPending(); Task { await store.refreshTrialReminder() } }
        }
        .onChange(of: router.gateRequests) { openFromShield() }
        .onChange(of: game.state.lastResult) { showPending() }   // yesterday can be scored a moment after launch
        .onChange(of: router.route) { old, new in
            // The last hit at the gate can beat the dragon: show the new one right away.
            if case .gate = old, new == nil { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { showPending() } }
        }
        .onAppear {
            showPending()
            #if DEBUG
            // Test shortcuts for screenshots: -tab clan|ranks|me|spells  -route paywall|result|newDragon
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-fromShield") { PendingRoute.save("gate"); openFromShield() }
            if args.contains("-demo") { game.testDemo() }
            if args.contains("-cleared") { game.testCleared() }
            if args.contains("-seen") { game.markResultSeen() }   // screenshots: skip yesterday's result
            if args.contains("-trialReminder") { Task { await TrialReminder.test() } }
            if let i = args.firstIndex(of: "-tab"), i + 1 < args.count {
                tab = ["clan": .clan, "ranks": .ranks, "me": .me, "spells": .spells][args[i + 1]] ?? .battle
            }
            if let i = args.firstIndex(of: "-route"), i + 1 < args.count {
                router.route = ["paywall": .paywall, "result": .result, "newDragon": .newDragon, "gate": .gate(nil)][args[i + 1]]
            }
            #endif
        }
        .fullScreenCover(item: $router.route) { r in
            switch r {
            case .gate(let id): BookGateView(spellID: id).id(gateNumber)
            case .result: BookResultView()
            case .newDragon: BookNewDragonView()
            case .paywall: PaywallView()
            }
        }
    }

    private var bossFraction: Double { Double(max(game.state.bossHP, 0)) / Double(game.state.dragon.hp) }

    /// "Face the dragon" on a sealed app opens the gate. A gate that is still open from before is replaced by a fresh one.
    private func openFromShield() {
        guard let r = PendingRoute.take() else { return }
        Notify.cancelGate()
        gateComing = true
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        let busy = window?.rootViewController?.presentedViewController != nil
        if busy { sheetReset += 1 }
        router.route = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + (busy ? 0.7 : 0.05)) {
            gateNumber += 1
            let p = r.components(separatedBy: "|")
            router.route = .gate(p.count > 1 ? UUID(uuidString: p[1]) : nil)
            gateComing = false
        }
    }

    /// After midnight show the result first, then a new dragon if a stage was cleared.
    private func showPending() {
        guard onboarded, router.route == nil, !gateComing else { return }
        if game.state.lastResult != nil && !game.state.resultSeen { router.route = .result }
        else if game.state.newDragonStage != nil { router.route = .newDragon }
    }
}

/// Glass bottom bar with the raised Battle button in the middle.
struct Dock: View {
    @Binding var tab: Tab
    var bossFraction: Double

    var body: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 0) {
                item(.spells, "book.pages", "Spells")
                item(.clan, "shield.lefthalf.filled", "Clan")
                Color.clear.frame(width: 84)
                item(.ranks, "trophy", "Ranks")
                item(.me, "person.crop.circle", "Me")
            }
            .frame(height: 62)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.panel))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(.white.opacity(0.09)))
            .shadow(color: Color(hex: 0x4B3B8F, alpha: 0.16), radius: 16, y: 8)

            Button { tab = .battle } label: {
                ZStack {
                    Circle().fill(Color.panel).frame(width: 78, height: 78).shadow(color: Color(hex: 0x4B3B8F, alpha: 0.15), radius: 8, y: -2)
                    Circle().trim(from: 0, to: bossFraction)
                        .stroke(Color.hp, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                        .rotationEffect(.degrees(-90)).frame(width: 70, height: 70)
                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: 0xFFD29C), .fire, Color(hex: 0xA8331A)], center: .init(x: 0.35, y: 0.28), startRadius: 2, endRadius: 40))
                        .frame(width: 58, height: 58)
                        .shadow(color: Color(hex: 0x7A2410), radius: 0, y: 5)
                        .shadow(color: .fire.opacity(0.5), radius: 12, y: 8)
                    Image(systemName: "flame.fill").font(.system(size: ts(24), weight: .bold, design: .look)).foregroundStyle(.white)
                }
            }
            .buttonStyle(.plain)
            .offset(y: -30)
            Text("Battle").font(AppFont.text(ts(11), .heavy)).foregroundStyle(tab == .battle ? Color.fire2 : Color.muted).offset(y: 44)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }

    private func item(_ t: Tab, _ icon: String, _ label: String) -> some View {
        Button { tab = t } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: ts(19), weight: .semibold, design: .look)).frame(height: 24)
                Text(label).font(AppFont.text(ts(11), .semibold))
            }
            .foregroundStyle(tab == t ? Color.brand : Color(hex: 0xA39CB8))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(tab == t ? Color.brand.opacity(0.1) : .clear).padding(.horizontal, 6))
        }
        .buttonStyle(.plain)
    }
}

struct ComingSoonView: View {
    var title: String, icon: String, text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title).font(AppFont.text(ts(30), .bold))
            VStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: ts(44), design: .look)).foregroundStyle(Color.fire2)
                Text(text).multilineTextAlignment(.center).foregroundStyle(Color.muted)
            }
            .frame(maxWidth: .infinity).glass(pad: 28)
            Spacer()
        }
        .padding(16)
    }
}
