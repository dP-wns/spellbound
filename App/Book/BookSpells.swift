import SwiftUI
import FamilyControls

/// Spells: the all-day seal, extra spells, and a contents page of presets.
struct BookSpellsView: View {
    @EnvironmentObject var game: GameModel
    @State private var editing: Spell?
    @State private var picking = false
    @State private var sel = FamilyActivitySelection()

    var body: some View {
        WorldPage(sky: Place.blue.sky, ground: 32) {
            PlaceTitle(title: "Spellbook", line: "Every spell you cast lives here.")
            sealFace.padding(.top, fit(44, 30))
        } scene: {
            PaperHills(place: .blue).frame(height: fit(170, 140))
        } content: {
            if !pretend && !game.authorized && game.sealStatus != .broken { warning.frame(maxWidth: .infinity, alignment: .leading).floatCard().padding(.top, 18) }
            seal.frame(maxWidth: .infinity, alignment: .leading)
            extra
            presets
        }
        .sheet(item: $editing) { sp in SpellEditor(spell: sp).environmentObject(game) }
        .familyActivityPicker(isPresented: $picking, selection: $sel)
        .onChange(of: picking) { _, open in if !open { game.setFoodList(sel) } }
        .onAppear {
            // Right after onboarding: open the most popular preset so the first spell takes one tap.
            if UserDefaults.standard.bool(forKey: "needsFirstSpell") && game.extraSpells.isEmpty && game.mainSeal == nil {
                UserDefaults.standard.set(false, forKey: "needsFirstSpell")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { editing = SpellBundle.all[0].makeSpell() }
            }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-edit") { editing = SpellBundle.all[0].makeSpell() }
            #endif
        }
    }

    /// Without access nothing can be sealed, so this comes first.
    private var warning: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Screen Time access is off").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.ink)
            Text("Your spells can't seal any apps yet.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).padding(.top, 2)
            Button("Turn it on") { Task { await game.requestAccess() } }.buttonStyle(.bookLink)
        }
    }

    // MARK: The seal
    private var pretend: Bool {   // screenshots: the simulator can't seal
        #if DEBUG
        return UserDefaults.standard.string(forKey: "bookOpen") == "working"
        #else
        return false
        #endif
    }
    private var sealBroken: Bool { !pretend && game.sealStatus == .broken }
    private var sealFace: some View {
        let set = game.mainSeal.map { !$0.isEmpty } ?? false, onBreak = game.breakEnds != nil, broken = sealBroken
        return HStack(spacing: 32) {
                GrandTome(phase: !set ? .none : onBreak || broken ? .open : .holding, selection: game.mainSeal?.selection ?? FamilyActivitySelection(), width: fit(146, 116)).padding(.leading, 14)
                VStack(alignment: .leading, spacing: 5) {
                    Text("All-day seal").font(.bookSerif(24)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                    if !set {
                        Text("Not cast yet. Choose the apps that feed your dragon.").font(.bookSans(BookSize.body, .medium)).foregroundStyle(Color.onSky).fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(onBreak ? "Open for a break" : broken ? "Not sealed right now" : "Holding").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(onBreak || broken ? Color.ink : Color(hex: 0x1F5A38))
                        Text("\(BookText.count(game.state.breaksToday, "break")) today").font(.bookSans(BookSize.body, .medium)).foregroundStyle(Color.onSky)
                    }
                }
        }
    }
    private var seal: some View {
        let main = game.mainSeal, set = main.map { !$0.isEmpty } ?? false, broken = sealBroken
        return VStack(alignment: .leading, spacing: 14) {
            // One app sits in the cover's ring. More of them line up here.
            if set, let main {
                let apps = SealedApps(selection: main.selection)
                if apps.count > 1 {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 40, maximum: 40), spacing: 12)], alignment: .leading, spacing: 12) {
                        ForEach(0..<apps.count, id: \.self) { apps.icon($0, 40) }
                    }
                    .padding(.top, 6)
                }
            }
            if broken { Button("Fix my seal") { Task { await game.fixSeal() } }.buttonStyle(ChunkyButton()) }
            if !set { Button("Choose your apps", action: pick).buttonStyle(ChunkyButton()) }
            else { Button("Edit apps", action: pick).buttonStyle(DarkButton()) }
        }
    }
    private func pick() { sel = game.foodList; picking = true }

    // MARK: Extra spells
    private var extra: some View {
        BookSection("Extra spells", note: game.extraSpells.isEmpty ? "optional" : "\(game.extraSpells.count) \(game.authorized ? "active" : "saved")") {
            if game.extraSpells.isEmpty {
                Text("Add a daily limit or a bedtime spell. Each one you keep adds damage.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
            }
            LazyVGrid(columns: Self.shelf, spacing: 26) {
                ForEach(game.extraSpells) { sp in Button { editing = sp } label: { tome(sp) }.buttonStyle(PressCard()) }
                Button { newSpell(Spell(name: "", limitMinutes: 30)) } label: { BlankTome(text: game.canAddSpell ? "Write a new spell" : "New spell, with Pro") }.buttonStyle(PressCard())
            }
        }
    }
    private static var shelf: [GridItem] { [GridItem(.adaptive(minimum: 145), spacing: 10, alignment: .top)] }
    private func tome(_ sp: Spell) -> some View {
        let rule = sp.isCurfew ? sp.bedtime : sp.limitMinutes == 0 ? "Locked all day" : "\(sp.limitMinutes) min a day"
        let broken = game.state.today[sp.id]?.broken == true, cast = (game.authorized || pretend) && !sp.isEmpty && !broken
        let note = broken ? "Broken today" : sp.isEmpty ? "No apps yet" : !cast ? "Not cast yet" : "Tap to edit"
        let apps = SealedApps(selection: sp.selection)
        return TomeCard(art: TomeArt.spell(sp), title: BookText.plain(sp.name), rule: rule, note: note, apps: apps, faded: !cast) {
            if apps.count > 1 { AppRow(count: apps.count) { apps.icon($0, $1) } }
        }
            .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton).accessibilityLabel("\(BookText.plain(sp.name)), \(rule), \(note)")
    }

    // MARK: Ready-made spells, as picture cards
    private var presets: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Ready-made spells").font(.bookSerif(24)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            Text("Tap one to start. You can change the time.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 2).padding(.bottom, 14)
            if let first = SpellBundle.all.first {
                Button { newSpell(first.makeSpell()) } label: { PresetCard(bundle: first, wide: true) }.buttonStyle(PressCard())
            }
            LazyVGrid(columns: Self.shelf, spacing: 26) {
                ForEach(SpellBundle.all.dropFirst()) { b in
                    Button { newSpell(b.makeSpell()) } label: { PresetCard(bundle: b) }.buttonStyle(PressCard())
                }
            }
            .padding(.top, 26)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 30)
    }

    /// Free plan allows 1 extra spell; more opens the paywall.
    private func newSpell(_ sp: Spell) {
        if game.canAddSpell { editing = sp } else { Router.shared.route = .paywall }
    }
}
