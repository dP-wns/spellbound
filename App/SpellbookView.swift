import SwiftUI
import FamilyControls

struct SpellbookView: View {
    @EnvironmentObject var game: GameModel
    @State private var editing: Spell?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ScreenHeader(title: "Spellbook", subtitle: "Your all-day seal, plus any extra rules you want.")

                SealCard()

                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(title: "Extra spells", trailing: game.extraSpells.isEmpty ? "optional" : "\(game.extraSpells.count) active")
                    if game.extraSpells.isEmpty {
                        HStack(spacing: 14) {
                            dragonImage(1).resizable().scaledToFit().frame(width: 70)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Want more rules?").font(AppFont.text(ts(18), .bold))
                                Text("Add a daily limit or a bedtime spell below. Each one adds damage.")
                                    .font(AppFont.text(ts(14))).foregroundStyle(Color.muted)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glass(radius: 20, pad: 16)
                    }
                    ForEach(game.extraSpells) { sp in
                        Button { editing = sp } label: { SpellCard(spell: sp, day: game.state.today[sp.id]) }.buttonStyle(.press)
                    }
                    Button { newSpell(Spell(name: "", limitMinutes: 30)) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill").font(.system(size: ts(20), design: .look))
                            Text("New spell").font(AppFont.text(ts(16), .bold))
                            if !game.canAddSpell {
                                Text("PRO").font(AppFont.text(ts(11), .heavy)).foregroundStyle(Color.onFire)
                                    .padding(.horizontal, 7).padding(.vertical, 3).background(Capsule().fill(Color.gold))
                            }
                        }
                        .foregroundStyle(Color.fire2)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.fire.opacity(0.06)))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.fire.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])))
                    }
                    .buttonStyle(.press)
                }

                recommended

                if !game.authorized {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color.fire2)
                        Text("Screen Time access is off, so spells can't seal apps yet. Turn it on in Me → Screen Time access.")
                            .font(AppFont.text(ts(14))).foregroundStyle(Color.ink)
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.fire.opacity(0.1)))
                }
                Color.clear.frame(height: 110)
            }
            .padding(.horizontal, 18)
        }
        .sheet(item: $editing) { sp in SpellEditor(spell: sp).environmentObject(game) }
        .onAppear {
            // Right after onboarding: open the most popular bundle so the first spell takes one tap.
            if UserDefaults.standard.bool(forKey: "needsFirstSpell") && game.extraSpells.isEmpty && game.mainSeal == nil {
                UserDefaults.standard.set(false, forKey: "needsFirstSpell")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { editing = SpellBundle.all[0].makeSpell() }
            }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-edit") { editing = SpellBundle.all[0].makeSpell() }
            #endif
        }
    }

    private var recommended: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Presets · 추천", trailing: "tap to add")
            BundleStrip { b in newSpell(b.makeSpell()) }
                .padding(.horizontal, -18)
        }
    }

    private var powerCard: some View {
        let avg = Double(game.spells.map(\.stars).reduce(0, +)) / Double(max(game.spells.count, 1))
        let power = GameRules.multiplier(stars: Int(avg.rounded()))
        let sealed = game.spells.filter { $0.isCurfew ? Monitoring.inCurfew($0) : (game.state.today[$0.id]?.broken == true || $0.limitMinutes == 0) }.count
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(String(format: "x%.1f", power)).font(AppFont.text(ts(38), .heavy)).foregroundStyle(Color.fire2)
                    .shadow(color: .fire.opacity(0.5), radius: 12)
                Text("Spell power").font(AppFont.text(ts(15), .bold))
                Text("\(game.spells.count) spell\(game.spells.count == 1 ? "" : "s") · \(sealed) sealed now")
                    .font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            }
            Spacer()
            wizardImage().resizable().scaledToFit().frame(height: 92)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .glass(radius: 22, pad: 0)
    }

    /// Free plan allows 1 spell; more opens the paywall.
    private func newSpell(_ sp: Spell) {
        if game.canAddSpell { editing = sp } else { Router.shared.route = .paywall }
    }
}

/// A spell in the list: real app icon, name, limit chip, stars, today's status.
struct SpellCard: View {
    var spell: Spell
    var day: SpellDay? = nil

    var body: some View {
        HStack(spacing: 14) {
            SpellIcon(selection: spell.selection, size: 50)
            VStack(alignment: .leading, spacing: 7) {
                Text(spell.name.isEmpty ? "Untitled spell" : spell.name)
                    .font(AppFont.text(ts(17), .semibold)).lineLimit(1)
                HStack(spacing: 8) {
                    LimitChip(spell: spell)
                    Stars(n: spell.stars)
                }
            }
            Spacer(minLength: 6)
            if day?.broken == true {
                Text("Broken").font(AppFont.text(ts(12), .bold)).foregroundStyle(Color.hp)
                    .padding(.horizontal, 8).padding(.vertical, 4).background(Capsule().fill(Color.hp.opacity(0.14)))
            }
            Image(systemName: "chevron.right").font(.system(size: ts(14), weight: .semibold, design: .look)).foregroundStyle(Color.muted)
        }
        .glass(radius: 20, pad: 14)
    }
}

struct LimitChip: View {
    var spell: Spell
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: spell.isCurfew ? "moon.fill" : spell.limitMinutes == 0 ? "lock.fill" : "hourglass")
                .font(AppFont.text(ts(11), .bold))
            Text(spell.isCurfew ? spell.curfewText : spell.limitMinutes == 0 ? "Locked" : "\(spell.limitMinutes) min a day")
                .font(AppFont.text(ts(13), .semibold))
        }
        .foregroundStyle(spell.isCurfew ? Color.mana : Color.fire2)
        .padding(.horizontal, 9).padding(.vertical, 4)
        .background(Capsule().fill((spell.isCurfew ? Color.mana : Color.fire).opacity(0.14)))
    }
}

struct Stars: View {
    var n: Int
    var size: CGFloat = 11
    var body: some View {
        HStack(spacing: 1.5) {
            ForEach(0..<5, id: \.self) { i in
                Image(systemName: "star.fill").font(.system(size: size, design: .look))
                    .foregroundStyle(i < n ? Color.fire2 : Color.ink.opacity(0.13))
            }
        }
    }
}

/// Ready-made bundles. Apple doesn't let apps pre-select other apps, so a bundle fills in
/// the name, emoji and limit, then opens the picker with a "pick these" guide.
struct SpellBundle: Identifiable, Equatable {
    let id: String
    let emoji: String
    let name: String
    let ko: String
    let apps: String
    let minutes: Int
    var tag: String? = nil
    var curfew: (Int, Int)? = nil
    var tint: UInt32 = 0xFF7A3D
    var symbol: String = "sparkles"
    var brands: [Brand] = []

    static func == (a: SpellBundle, b: SpellBundle) -> Bool { a.id == b.id }

    func makeSpell() -> Spell {
        Spell(name: "\(emoji) \(name)", limitMinutes: minutes, curfewStart: curfew?.0, curfewEnd: curfew?.1)
    }
    var limitText: String {
        if let c = curfew { return "\(Spell.clock(c.0))–\(Spell.clock(c.1))" }
        return minutes == 0 ? "Locked" : "\(minutes) min"
    }

    static let all: [SpellBundle] = [
        .init(id: "short", emoji: "📱", name: "Short-form", ko: "숏폼", apps: "Instagram, YouTube, TikTok", minutes: 30, tag: "Top", tint: 0xFF5A7A, symbol: "play.rectangle.fill", brands: [.instagram, .youtube, .tiktok]),
        .init(id: "social", emoji: "👥", name: "Social media", ko: "SNS", apps: "Instagram, X, Threads, Facebook", minutes: 45, tint: 0x5A8CFF, symbol: "bubble.left.and.bubble.right.fill", brands: [.instagram, .x, .threads, .facebook]),
        .init(id: "games", emoji: "🎮", name: "Games", ko: "게임", apps: "The Games category or your games", minutes: 60, tint: 0x4FD889, symbol: "gamecontroller.fill", brands: [.games]),
        .init(id: "webtoon", emoji: "📖", name: "Webtoon", ko: "웹툰", apps: "Naver Webtoon, Kakao Page", minutes: 30, tint: 0x00DC64, symbol: "book.fill", brands: [.webtoon, .kakaopage]),
        .init(id: "night", emoji: "🌙", name: "Bedtime", ko: "취침 모드", apps: "Anything you scroll in bed", minutes: 0, tag: "New", curfew: (23 * 60, 7 * 60), tint: 0x8A7BFF, symbol: "moon.stars.fill"),
        .init(id: "shop", emoji: "🛍️", name: "Shopping", ko: "쇼핑", apps: "Coupang, Musinsa, Amazon", minutes: 20, tint: 0xFFB84D, symbol: "bag.fill", brands: [.coupang, .musinsa, .amazon]),
        .init(id: "exam", emoji: "📚", name: "Exam mode", ko: "시험 모드", apps: "Everything fun, locked all day", minutes: 0, tag: "Hardest", tint: 0xE5484D, symbol: "graduationcap.fill"),
    ]
    static func matching(_ spell: Spell) -> SpellBundle? { all.first { spell.name == "\($0.emoji) \($0.name)" } }
}

/// Horizontal row of bundle cards.
struct BundleStrip: View {
    var selected: String? = nil
    var onPick: (SpellBundle) -> Void
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(SpellBundle.all) { b in
                    Button { onPick(b) } label: { PresetCard(bundle: b, selected: selected == b.id).frame(width: 164) }.buttonStyle(PressCard())
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 4)
        }
        .scrollClipDisabled()
    }
}

struct SpellEditor: View {
    @EnvironmentObject var game: GameModel
    @Environment(\.dismiss) private var dismiss
    @State var spell: Spell
    @State private var picking = false
    @State private var bundle: SpellBundle?
    @FocusState private var nameFocused: Bool

    private var isNew: Bool { !game.spells.contains { $0.id == spell.id } }
    private let nameIdeas = ["📱 Short-form", "👥 Social media", "🎮 Games", "📖 Webtoon", "🌙 Bedtime", "🛍️ Shopping", "📺 YouTube", "📸 Instagram", "🎵 TikTok"]
    private let quickMinutes = [0, 10, 15, 30, 45, 60, 90]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    if isNew {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle(title: "Ready-made spells").padding(.horizontal, 18)
                            BundleStrip(selected: bundle?.id) { b in
                                bundle = b
                                let made = b.makeSpell()
                                spell.name = made.name
                                spell.limitMinutes = made.limitMinutes
                                spell.curfewStart = made.curfewStart
                                spell.curfewEnd = made.curfewEnd
                                picking = true
                            }
                        }
                    }

                    group("1", "Choose apps", trailing: spell.isEmpty ? "" : appCount) {
                        if let b = bundle, spell.isEmpty {
                            HStack(spacing: 10) {
                                if b.brands.isEmpty { Image(systemName: "lightbulb.fill").foregroundStyle(Color.gold) }
                                else { IconStack(brands: b.brands, size: 26) }
                                AppFont.rich("Pick: **\(b.apps)**", ts(14))
                            }
                            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.brand.opacity(0.08)))
                        }
                        if game.foodList.applicationTokens.isEmpty || spell.isMain {
                            Button { picking = true } label: { appsCard }.buttonStyle(.press)
                        } else {
                            appsCard
                        }
                    }
                    .familyActivityPicker(isPresented: $picking, selection: $spell.selection)

                    group("2", "Name it") {
                        TextField("Spell name", text: $spell.name, prompt: Text("e.g. Short-form").foregroundStyle(Color.muted))
                            .font(AppFont.text(ts(18), .semibold))
                            .focused($nameFocused)
                            .padding(.horizontal, 16).padding(.vertical, 15)
                            .background(BookWell())
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(nameFocused ? Color.brand : .clear, lineWidth: 2))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(nameIdeas, id: \.self) { n in
                                    let on = spell.name == n
                                    Button { spell.name = n } label: {
                                        Text(BookText.plain(n)).font(AppFont.text(ts(14), .semibold))
                                            .foregroundStyle(on ? Color.onBrand : Color.ink)
                                            .padding(.horizontal, 13).padding(.vertical, 8)
                                            .background(Capsule().fill(on ? Color.brand : Color.ink.opacity(0.07)))
                                            .overlay(Capsule().stroke(Color.white.opacity(on ? 0 : 0.08)))
                                    }
                                    .buttonStyle(.press)
                                }
                            }
                            .padding(.horizontal, 18)
                        }
                        .padding(.horizontal, -18)
                    }

                    group("3", "When does it seal?") {
                        HStack(spacing: 10) {
                            modeCard(curfew: false, icon: "hourglass", title: "Daily limit", sub: "Seals after X minutes")
                            modeCard(curfew: true, icon: "moon.fill", title: "Bedtime", sub: "Seals on a schedule")
                        }
                        if spell.isCurfew { curfewSection } else { limitSection }
                    }

                    if !isNew {
                        Button(role: .destructive) { game.delete(spell); dismiss() } label: {
                            Label("Delete this spell", systemImage: "trash").font(AppFont.text(ts(15), .semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .foregroundStyle(Color.hp)
                    }
                }
                .padding(.vertical, 18)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 6) {
                    Button(spell.isEmpty ? "Choose apps first" : isNew ? "Seal this spell" : "Save changes") {
                        if spell.name.trimmingCharacters(in: .whitespaces).isEmpty { spell.name = bundle.map { "\($0.emoji) \($0.name)" } ?? "✨ My spell" }
                        game.save(spell)
                        dismiss()
                    }
                    .buttonStyle(ChunkyButton())
                    .disabled(spell.isEmpty || (spell.isCurfew && spell.curfewLength < Spell.shortestBedtime))
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 6)
                .background(LinearGradient(colors: [Color.airSky.opacity(0), Color.airSky.opacity(0.95), .airSky], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
            }
            .onAppear {
                // Opened from a bundle card on the Spells tab: show its guide and open the picker.
                if isNew && spell.isEmpty, let b = SpellBundle.matching(spell) {
                    bundle = b
                    #if DEBUG
                    if ProcessInfo.processInfo.arguments.contains("-edit") { return }
                    #endif
                    if game.foodList.applicationTokens.isEmpty {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { picking = true }
                    }
                }
            }
            .foregroundStyle(Color.ink)
            .background(Air())
            .navigationTitle(isNew ? "New spell" : "Edit spell")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { Text("Cancel").font(AppFont.text(16, .semibold)) } } }
        }
        .preferredColorScheme(.light)
    }

    /// Numbered step with a title.
    private func group<C: View>(_ n: String, _ title: String, trailing: String = "", @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text(n).font(AppFont.text(ts(13), .heavy)).foregroundStyle(Color.onBrand)
                    .frame(width: 26, height: 26).background(Circle().fill(Color.brand).lit(Circle()).shadow(color: Color.brandEdge.opacity(0.35), radius: 4, y: 3))
                Text(title).font(AppFont.title(ts(20), .bold))
                Spacer()
                Text(trailing).font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            }
            content()
        }
        .padding(.horizontal, 18)
    }

    private func modeCard(curfew: Bool, icon: String, title: String, sub: String) -> some View {
        let on = spell.isCurfew == curfew
        return Button {
            withAnimation(.snappy) {
                if curfew { spell.curfewStart = spell.curfewStart ?? 23 * 60; spell.curfewEnd = spell.curfewEnd ?? 7 * 60 }
                else { spell.curfewStart = nil; spell.curfewEnd = nil }
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon).font(.system(size: ts(18), weight: .bold)).foregroundStyle(on ? Color.brand : Color.muted)
                Text(title).font(AppFont.text(ts(16), .bold)).foregroundStyle(Color.ink)
                Text(sub).font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .floatCard(radius: 20, pad: 0)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(on ? Color.brand : .clear, lineWidth: 2.5))
        }
        .buttonStyle(.press)
    }

    private var limitSection: some View {
        VStack(spacing: 16) {
            VStack(spacing: 2) {
                Text(spell.limitMinutes == 0 ? "Locked" : "\(spell.limitMinutes) min")
                    .font(AppFont.text(ts(40), .heavy))
                    .foregroundStyle(spell.limitMinutes == 0 ? Color.good : Color.ink)
                    .contentTransition(.numericText())
                Text(spell.limitMinutes == 0 ? "sealed all day" : "a day, then it seals")
                    .font(AppFont.text(ts(14))).foregroundStyle(Color.muted)
            }
            .frame(maxWidth: .infinity)
            Slider(value: Binding(get: { Double(spell.limitMinutes) }, set: { spell.limitMinutes = Int($0) }), in: 0...120, step: 5)
                .tint(.brand)
            HStack(spacing: 6) {
                ForEach(quickMinutes, id: \.self) { m in
                    let on = spell.limitMinutes == m
                    Button { withAnimation(.snappy) { spell.limitMinutes = m } } label: {
                        Text(m == 0 ? "0" : "\(m)").font(AppFont.text(ts(14), .bold))
                            .foregroundStyle(on ? Color.onBrand : Color.ink)
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 10).fill(on ? Color.brand : Color.ink.opacity(0.06)))
                    }
                    .buttonStyle(.press)
                }
            }
            Divider().overlay(Color.line)
            HStack {
                Text("Spell strength").font(AppFont.text(ts(14), .semibold))
                Spacer()
                Stars(n: spell.stars, size: 13)
                Text(String(format: "x%.2f", GameRules.multiplier(stars: spell.stars)))
                    .font(AppFont.text(ts(15), .heavy)).foregroundStyle(Color.brand)
            }
            Text("Lower limit = more stars = harder hits.")
                .font(AppFont.text(ts(13))).foregroundStyle(Color.muted).frame(maxWidth: .infinity, alignment: .leading)
        }
        .glass(radius: 20, pad: 16)
    }

    private var curfewSection: some View {
        VStack(spacing: 12) {
            timeRow("Seal from", Binding(get: { spell.curfewStart ?? 0 }, set: { spell.curfewStart = $0 }))
            Divider().overlay(Color.line)
            timeRow("Open again at", Binding(get: { spell.curfewEnd ?? 0 }, set: { spell.curfewEnd = $0 }))
            if spell.curfewLength < Spell.shortestBedtime {
                Text("Bedtime needs at least \(Spell.shortestBedtime) minutes.").font(AppFont.text(ts(14))).foregroundStyle(Color.fire2)
            }
            Divider().overlay(Color.line)
            HStack {
                Text("Spell strength").font(AppFont.text(ts(14), .semibold))
                Spacer()
                Stars(n: 4, size: 13)
                Text("x1.75").font(AppFont.text(ts(15), .heavy)).foregroundStyle(Color.fire2)
            }
            Text("Sealed every night on schedule. Keep it and the dragon takes a big hit.")
                .font(AppFont.text(ts(13))).foregroundStyle(Color.muted).frame(maxWidth: .infinity, alignment: .leading)
        }
        .glass(radius: 20, pad: 16)
    }

    private var appCount: String {
        let a = spell.selection.applicationTokens.count, c = spell.selection.categoryTokens.count, w = spell.selection.webDomainTokens.count
        return [a > 0 ? "\(a) app\(a == 1 ? "" : "s")" : nil, c > 0 ? "\(c) categor\(c == 1 ? "y" : "ies")" : nil, w > 0 ? "\(w) site\(w == 1 ? "" : "s")" : nil]
            .compactMap { $0 }.joined(separator: " · ")
    }

    @ViewBuilder private var appsCard: some View {
        let shelf = Array(game.foodList.applicationTokens)
        if !shelf.isEmpty && !spell.isMain {
            VStack(alignment: .leading, spacing: 12) {
                Text("Tap from your dragon-food apps").font(AppFont.text(ts(14), .semibold)).foregroundStyle(Color.muted)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 56, maximum: 64), spacing: 12)], alignment: .leading, spacing: 12) {
                    ForEach(shelf, id: \.self) { t in
                        let on = spell.selection.applicationTokens.contains(t)
                        Button {
                            if on { spell.selection.applicationTokens.remove(t) } else { spell.selection.applicationTokens.insert(t) }
                        } label: {
                            Label(t).labelStyle(.iconOnly).scaleEffect(1.7).frame(width: 56, height: 56)
                                .opacity(on ? 1 : 0.4)
                                .overlay(alignment: .topTrailing) {
                                    Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: ts(18), weight: .bold))
                                        .foregroundStyle(on ? Color.brand : Color.ink.opacity(0.25)).background(Circle().fill(Color.bg)).offset(x: 6, y: -6)
                                }
                        }
                        .buttonStyle(.press)
                    }
                }
                Button { picking = true } label: {
                    Label("Other apps…", systemImage: "plus").font(AppFont.text(ts(14), .bold)).foregroundStyle(Color.brand)
                        .padding(.horizontal, 12).padding(.vertical, 7).background(Capsule().fill(Color.brand.opacity(0.15)))
                }
                .buttonStyle(.press)
            }
            .glass(radius: 20, pad: 16)
        } else if spell.isEmpty {
            HStack(spacing: 14) {
                Image(systemName: "plus").font(.system(size: ts(20), weight: .bold)).foregroundStyle(Color.brand)
                    .frame(width: 50, height: 50)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.brand.opacity(0.15)))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Choose apps").font(AppFont.text(ts(17), .bold)).foregroundStyle(Color.ink)
                    Text("Instagram, YouTube, TikTok, games…").font(AppFont.text(ts(14))).foregroundStyle(Color.muted)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: ts(14), weight: .semibold)).foregroundStyle(Color.muted)
            }
            .glass(radius: 20, pad: 16)
        } else {
            VStack(alignment: .leading, spacing: 14) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 52, maximum: 60), spacing: 12)], alignment: .leading, spacing: 12) {
                    ForEach(Array(spell.selection.applicationTokens), id: \.self) { t in
                        tile { Label(t).labelStyle(.iconOnly).scaleEffect(1.7) }
                    }
                    ForEach(Array(spell.selection.categoryTokens), id: \.self) { t in
                        tile { Label(t).labelStyle(.iconOnly).scaleEffect(1.7) }
                    }
                    ForEach(Array(spell.selection.webDomainTokens), id: \.self) { t in
                        tile { Label(t).labelStyle(.iconOnly).scaleEffect(1.3) }
                    }
                }
                HStack {
                    Text("Tap to add or remove").font(AppFont.text(ts(14))).foregroundStyle(Color.muted)
                    Spacer()
                    Label("Edit", systemImage: "pencil").font(AppFont.text(ts(14), .bold)).foregroundStyle(Color.brand)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(Color.brand.opacity(0.15)))
                }
            }
            .glass(radius: 20, pad: 16)
        }
    }

    private func timeRow(_ label: String, _ minutes: Binding<Int>) -> some View {
        HStack {
            Text(label).font(AppFont.text(ts(16), .semibold))
            Spacer()
            DatePicker("", selection: Binding(
                get: { Calendar.current.date(bySettingHour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60, second: 0, of: Date()) ?? Date() },
                set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); minutes.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0) }),
                displayedComponents: .hourAndMinute)
                .labelsHidden()
        }
    }

    private func tile<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        c().frame(width: 52, height: 52)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.ink.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.ink.opacity(0.08)))
    }
}
