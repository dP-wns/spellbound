import SwiftUI

/// Sample players shown until the online server exists. Your own numbers are real.
enum Sample {
    struct Player: Identifiable { let id = UUID(); let name: String; let place: String; let stage: Int; let damage: Int; let move: Int }
    static let world: [Player] = [
        .init(name: "luna.exe", place: "🇯🇵", stage: 31, damage: 4210, move: 2), .init(name: "minjun_k", place: "🇰🇷", stage: 28, damage: 3988, move: 0),
        .init(name: "focusfox", place: "🇺🇸", stage: 29, damage: 3940, move: -1), .init(name: "sleepyowl", place: "🇬🇧", stage: 22, damage: 3612, move: 1),
        .init(name: "hyeri.dev", place: "🇰🇷", stage: 25, damage: 3580, move: 3), .init(name: "noscrollnate", place: "🇺🇸", stage: 19, damage: 3401, move: -2),
        .init(name: "kaito", place: "🇯🇵", stage: 24, damage: 3377, move: 0), .init(name: "ari_studies", place: "🇨🇦", stage: 17, damage: 3290, move: 4),
        .init(name: "dohyun", place: "🇰🇷", stage: 21, damage: 3251, move: -1), .init(name: "maya", place: "🇦🇺", stage: 15, damage: 2980, move: 0),
        .init(name: "jiwoo", place: "🇰🇷", stage: 16, damage: 2120, move: 1), .init(name: "theo", place: "🇩🇪", stage: 9, damage: 1340, move: 0),
        .init(name: "sumin", place: "🇰🇷", stage: 9, damage: 980, move: -1), .init(name: "ben", place: "🇺🇸", stage: 3, damage: 420, move: 0),
    ]
    static let korea = world.filter { $0.place == "🇰🇷" } + [
        .init(name: "수능가즈아", place: "🇰🇷", stage: 18, damage: 3102, move: 5), .init(name: "yuna.k", place: "🇰🇷", stage: 20, damage: 2955, move: -2),
        .init(name: "seojun", place: "🇰🇷", stage: 14, damage: 1870, move: 1), .init(name: "chae", place: "🇰🇷", stage: 12, damage: 801, move: 0),
    ]
    static let clans: [Player] = [
        .init(name: "Dopamine Detox", place: "8 members", stage: 0, damage: 3120, move: 1), .init(name: "고3 생존단", place: "32 members", stage: 0, damage: 2980, move: 0),
        .init(name: "Deep Work Guild", place: "50 members", stage: 0, damage: 2910, move: -1), .init(name: "Night Owls", place: "5 members", stage: 0, damage: 2866, move: 4),
        .init(name: "No Reels Club", place: "21 members", stage: 0, damage: 2700, move: 0), .init(name: "밤샘금지", place: "14 members", stage: 0, damage: 2655, move: -2),
        .init(name: "Monk Mode", place: "40 members", stage: 0, damage: 2600, move: 1), .init(name: "Touch Grass", place: "12 members", stage: 0, damage: 1540, move: 0),
    ]
    static let clanmates: [Player] = [
        .init(name: "jiwoo", place: "all holding", stage: 16, damage: 2990, move: 0), .init(name: "sumin", place: "spell broken", stage: 9, damage: 1240, move: 0),
        .init(name: "haeun", place: "all holding", stage: 6, damage: 910, move: 0), .init(name: "alex", place: "5 min left on IG", stage: 5, damage: 880, move: 0),
    ]
}

struct PreviewBanner: View {
    var text: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "sparkles").foregroundStyle(Color.brand)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
        .font(.bookSans(BookSize.caption)).foregroundStyle(Color.muted)
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6)
    }
}

// MARK: - Ranks
struct RanksView: View {
    @EnvironmentObject var game: GameModel
    @AppStorage("wizardName") private var name = "Wizard"
    @State private var tab = 0
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let me = Sample.Player(name: "\(name.isEmpty ? "Wizard" : name) (you)", place: "🇰🇷", stage: game.state.stage, damage: game.state.weekDamage, move: 0)
        let base = tab == 0 ? Sample.world : tab == 1 ? Sample.korea : tab == 2 ? Array(Sample.world.suffix(5)) : Sample.clans
        let myClan = Sample.Player(name: "\(game.state.clanName ?? "") (yours)", place: "your clan", stage: 0, damage: game.state.raidDamage, move: 0)
        let mine = tab == 3 ? (game.state.clanName == nil ? nil : myClan) : me
        let list = (base + (mine.map { [$0] } ?? [])).sorted { $0.damage > $1.damage }

        WorldPage(sky: Place.gold.sky, ground: -14) {
            HStack(alignment: .top) {
                PlaceTitle(title: "Ranks", line: "Damage this week. Resets Monday.")
                Spacer(minLength: 0)
                HStack(spacing: 6) { Image(systemName: "trophy.fill").foregroundStyle(Color.goldLeaf); Text(league).foregroundStyle(Color.ink) }
                    .font(.bookSans(BookSize.caption, .semibold)).padding(.horizontal, 12).padding(.vertical, 8)
                    .glassSurface(Capsule(), tint: .white.opacity(0.35), taps: false).fixedSize()
            }
            tabs.padding(.top, 16)
            podium(Array(list.prefix(3))).padding(.top, 24).id(tab)
                #if DEBUG
                .onAppear { if UserDefaults.standard.bool(forKey: "ranksClans") { tab = 3 } }   // screenshots
                #endif
        } scene: {
            PaperHills(place: .gold.with(.arena), rise: 130).frame(height: 230 + 130)
        } content: {
            VStack(spacing: 0) {
                ForEach(Array(list.enumerated().dropFirst(3)), id: \.element.id) { i, p in
                    let isMe = p.name.hasSuffix("(you)") || p.name.hasSuffix("(yours)")
                    row(i + 1, p, isMe: isMe)
                    if i < list.count - 1 && !isMe { BookLine().padding(.leading, 44) }
                }
            }
            .padding(.horizontal, -6)
            PreviewBanner(text: "Preview: other players are examples until online rankings launch. Your damage is real.").padding(.top, 16)
        }
    }

    private var tabs: some View {
        HStack(spacing: 0) {
            ForEach(Array(["World", "Korea", "Friends", "Clans"].enumerated()), id: \.offset) { i, t in
                Button { withAnimation(still ? nil : .spring(duration: 0.3, bounce: 0.2)) { tab = i } } label: {
                    Text(t).font(.bookSans(BookSize.caption, tab == i ? .bold : .medium)).foregroundStyle(tab == i ? Color.brand : Color.onSky)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background { if tab == i { Capsule().fill(.white).shadow(color: .cardShadow, radius: 7, y: 4).padding(3) } }
                        .contentShape(Capsule())
                }
                .buttonStyle(.press).accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }
        .background(Capsule().fill(.white.opacity(0.5)))
        .sensoryFeedback(.selection, trigger: tab)
    }

    /// The top three stand on blocks: second, first, third.
    private func podium(_ top: [Sample.Player]) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            ForEach([1, 0, 2].filter { $0 < top.count }, id: \.self) { i in
                let p = top[i], first = i == 0
                VStack(spacing: 0) {
                    if first { Image(systemName: "crown.fill").font(.system(size: 20)).foregroundStyle(LinearGradient(colors: [Color(hex: 0xFFD97A), Color(hex: 0xC98A1A)], startPoint: .top, endPoint: .bottom)).shadow(color: .cardShadow, radius: 3, y: 2).padding(.bottom, 4) }
                    PlayerAvatar(name: p.name, size: first ? 92 : 70, clan: tab == 3)
                        .shadow(color: Color(hex: 0x5A3A1C, alpha: 0.25), radius: 10, y: 7).padding(.bottom, -14).zIndex(1)
                    VStack(spacing: 3) {
                        Text("\(i + 1)").font(.bookSerif(first ? 34 : 26)).foregroundStyle([Color(hex: 0x9A6A10), Color(hex: 0x646A7D), Color(hex: 0x94512A)][i])
                        Text(p.name).font(.bookSans(BookSize.caption, .semibold)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                        Text(p.damage.formatted()).font(.bookSans(BookSize.body, .bold)).foregroundStyle(Color.ink).monospacedDigit()
                    }
                    .padding(.top, 22).padding(.horizontal, 6)
                    .frame(maxWidth: .infinity).frame(height: ts([166, 140, 122][i]), alignment: .top)
                    .background {
                        let block = UnevenRoundedRectangle(topLeadingRadius: 24, bottomLeadingRadius: 14, bottomTrailingRadius: 14, topTrailingRadius: 24, style: .continuous)
                        block.fill(LinearGradient(colors: [.white, [Color(hex: 0xF6DFA6), Color(hex: 0xDFE2EE), Color(hex: 0xF0CDB4)][i]], startPoint: .top, endPoint: .bottom))
                            .overlay(block.strokeBorder(.white.opacity(0.9), lineWidth: 1.5)).compositingGroup()
                            .shadow(color: Color(hex: 0x5A3A1C, alpha: 0.18), radius: 14, y: 9)
                    }
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Number \(i + 1), \(p.name), \(p.damage) damage")
            }
        }
    }

    private var league: String {
        let w = game.state.weekDamage
        return w >= 3000 ? "Archmage" : w >= 1500 ? "Sorcerer" : w >= 500 ? "Adept" : "Apprentice"
    }

    private func row(_ rank: Int, _ p: Sample.Player, isMe: Bool) -> some View {
        HStack(spacing: 10) {
            Text("\(rank)").font(.bookSerif(BookSize.body)).foregroundStyle(isMe ? Color.brand : Color.muted).monospacedDigit().frame(width: 26)
            PlayerAvatar(name: p.name, size: 46, clan: tab == 3)
            VStack(alignment: .leading, spacing: 2) {
                Text(p.name).font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.ink).lineLimit(1)
                HStack(spacing: 6) {
                    Text(p.stage > 0 ? "\(p.place) Chapter \(p.stage)" : p.place).foregroundStyle(Color.muted)
                    if p.move != 0 {
                        HStack(spacing: 2) { Image(systemName: p.move > 0 ? "arrow.up" : "arrow.down").font(.system(size: 9, weight: .heavy)); Text("\(abs(p.move))") }
                            .foregroundStyle(p.move > 0 ? Color.good : Color.fire)
                            .accessibilityElement(children: .ignore).accessibilityLabel("\(p.move > 0 ? "up" : "down") \(abs(p.move))")
                    }
                }
                .font(.bookSans(BookSize.caption))
            }
            Spacer(minLength: 4)
            Text(p.damage.formatted()).font(.bookSans(BookSize.body, .bold)).foregroundStyle(isMe ? Color.brand : Color.ink).monospacedDigit()
        }
        .padding(.horizontal, 8).padding(.vertical, 9)
        .background {
            if isMe {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.brand, lineWidth: 2))
                    .shadow(color: Color.brandEdge.opacity(0.22), radius: 10, y: 6)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Clan
struct ClanView: View {
    @EnvironmentObject var game: GameModel
    @AppStorage("wizardName") private var name = "Wizard"
    @State private var code = ""
    @State private var newName = ""
    @State private var poked: Set<String> = []

    var body: some View {
        #if DEBUG
        let clan = ProcessInfo.processInfo.arguments.contains("-inClan") ? "Night Owls" : game.state.clanName   // screenshots
        #else
        let clan = game.state.clanName
        #endif
        return Group { if let clan { inClan(clan) } else { noClan } }
    }

    private func inClan(_ clan: String) -> some View {
        let mates = Sample.clanmates
        let raidTotal = min(GameRules.raidBossHP, game.state.raidDamage + mates.reduce(0) { $0 + $1.damage })
        return WorldPage(sky: Place.plum.sky, ground: 60) {
            HStack(alignment: .top) {
                PlaceTitle(title: clan, line: members(mates.count + 1))
                Spacer(minLength: 0)
                ShareLink(item: "Join my Spellbound clan \"\(clan)\" with code \(game.state.clanCode ?? "")") {
                    Chip(text: "Invite", color: .brand).frame(minHeight: 44)
                }
            }
            HStack(alignment: .bottom, spacing: -6) {
                PlayerAvatar(name: "\(name.isEmpty ? "Wizard" : name) (you)", size: 58)
                PlayerAvatar(name: mates[0].name, size: 58)
                PlayerAvatar(name: clan, size: 104, clan: true).zIndex(1)
                PlayerAvatar(name: mates[1].name, size: 58)
                PlayerAvatar(name: mates[2].name, size: 58)
            }
            .shadow(color: Color(hex: 0x2A1608, alpha: 0.2), radius: 8, y: 6).frame(maxWidth: .infinity).padding(.top, 18).accessibilityHidden(true)
        } scene: {
            PaperHills(place: .plum.with(.castle), rise: 130, size: 0.62).frame(height: 170 + 130)
        } content: {
            VStack(alignment: .leading, spacing: 8) {
                Text("Weekly raid, resets Monday").font(.bookSans(BookSize.caption, .semibold)).foregroundStyle(Color(hex: 0xF3C969))
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Abyss Wyrm").font(.bookSerif(BookSize.title)).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
                        Text("Everyone's damage hits one giant dragon. Beat it and everyone gets a chest.").font(AppFont.text(ts(13))).foregroundStyle(.white.opacity(0.85))
                    }
                    dragonImage(10).resizable().scaledToFit().frame(width: 112).shadow(color: .black.opacity(0.4), radius: 9, y: 7).hueRotation(.degrees(230)).bob()
                }
                GlossBar(value: Double(raidTotal) / Double(GameRules.raidBossHP), colors: [Color(hex: 0x8A3FB8), Color(hex: 0xF3C969)], height: 14, track: .white.opacity(0.16))
                HStack {
                    Text("\(raidTotal.formatted()) of \(GameRules.raidBossHP.formatted()) damage").font(AppFont.text(ts(13))).foregroundStyle(.white.opacity(0.85))
                    Spacer()
                    Text("You: \(game.state.raidDamage)").font(AppFont.text(ts(13), .bold)).foregroundStyle(Color(hex: 0xF3C969))
                }
            }
            .padding(18)
            .foregroundStyle(.white)
            .background {
                let shape = RoundedRectangle(cornerRadius: LookShape.card, style: .continuous)
                shape.fill(LinearGradient(colors: [Color(hex: 0x4A3A86), Color(hex: 0x2A2140)], startPoint: .topTrailing, endPoint: .bottomLeading))
                    .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5)).compositingGroup()
                    .shadow(color: Color(hex: 0x2A2140, alpha: 0.35), radius: 18, y: 11)
            }
            .padding(.top, -72)

            SectionTitle(title: "Members", trailing: "damage this week").padding(.top, 26)
            VStack(spacing: 0) {
                memberRow("\(name.isEmpty ? "Wizard" : name) (you)", status: "all holding", stage: game.state.stage, dmg: game.state.weekDamage, me: true)
                ForEach(mates) { m in BookLine().padding(.leading, 56); memberRow(m.name, status: m.place, stage: m.stage, dmg: m.damage, me: false) }
            }
            .padding(.horizontal, -6).padding(.top, 6)
            PreviewBanner(text: "Preview: members are examples until online clans launch.").padding(.top, 14)
            Button("Leave clan", role: .destructive) { game.leaveClan() }.buttonStyle(BookLinkStyle(color: .fire)).frame(maxWidth: .infinity).padding(.top, 10)
        }
    }

    private func memberRow(_ n: String, status: String, stage: Int, dmg: Int, me: Bool) -> some View {
        let bad = status.contains("broken"), warn = status.contains("left")
        return HStack(spacing: 10) {
            PlayerAvatar(name: n, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(n).font(AppFont.text(ts(15), .semibold))
                HStack(spacing: 6) {
                    Text("Chapter \(stage)").font(AppFont.text(ts(12))).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.8)
                    Text(status).font(AppFont.text(ts(11), .semibold)).lineLimit(1).minimumScaleFactor(0.8).fixedSize()
                        .foregroundStyle(bad ? Color.hp : warn ? Color.fire2 : Color.good)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill((bad ? Color.hp : warn ? Color.fire2 : Color.good).opacity(0.12)))
                }
            }
            Spacer()
            Text(dmg.formatted()).font(AppFont.text(ts(15), .bold)).foregroundStyle(me ? Color.brand : Color.ink).monospacedDigit()
            if !me {
                Button { poked.insert(n) } label: {
                    Image(systemName: poked.contains(n) ? "checkmark" : "hand.point.right.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(poked.contains(n) ? Color.good : Color.brand)
                        .frame(width: 44, height: 44).contentShape(Circle()).glassSurface(Circle(), tint: .white.opacity(0.4))
                }
                    .buttonStyle(.press).accessibilityLabel("Poke \(n)").disabled(poked.contains(n))
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 9)
    }

    /// The code only exists for a real clan.
    private func members(_ n: Int) -> String {
        guard let code = game.state.clanCode, !code.isEmpty else { return "\(n) members, one raid dragon" }
        return "\(n) members, invite code \(code)"
    }

    private var noClan: some View {
        WorldPage(sky: Place.plum.sky, ground: 4) {
            PlaceTitle(title: "Clan", line: "Clans share a weekly raid dragon. When one member slips, the whole clan feels it.")
            FallenDragon().frame(maxWidth: .infinity).padding(.top, 6)
        } scene: {
            PaperHills(place: .plum.with(.castle), rise: 130, size: 0.62).frame(height: 150 + 130)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Got an invite?")
            TextField("Invite code", text: $code, prompt: Text("Invite code").foregroundStyle(Color.muted))
                .textInputAutocapitalization(.characters).autocorrectionDisabled()
                .font(.bookSans(BookSize.body, .medium))
                .padding(16).background(BookWell())
            Button("Join with code") { game.joinClan(code: code) }.buttonStyle(ChunkyButton()).disabled(code.count < 4)
            }
            VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Or create one")
            TextField("Clan name", text: $newName, prompt: Text("Clan name, e.g. Night Owls").foregroundStyle(Color.muted))
                .font(.bookSans(BookSize.body, .medium))
                .padding(16).background(BookWell())
            Button("Create a clan") { game.createClan(newName) }.buttonStyle(DarkButton())
            }.padding(.top, 30)
            PreviewBanner(text: "Clans work on this phone for now. Friends can join for real once the online server launches.").padding(.top, 20)
        }
    }
}

/// The raid dragon after a good week: flat on its back, with the clan standing around it.
struct FallenDragon: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse().fill(RadialGradient(colors: [Color(hex: 0x2A1608, alpha: 0.3), .clear], center: .center, startRadius: 0, endRadius: 150)).frame(width: 300, height: 300).scaleEffect(y: 0.13).frame(height: 40).offset(y: 14)
            BeatenDragon(stage: 10, width: 200, hue: 230).rotationEffect(.degrees(-82)).frame(width: 190, height: 178).offset(x: 6, y: 6)
                .shadow(color: Color(hex: 0x2A1608, alpha: 0.25), radius: 8, y: 7)
            HStack { PlayerAvatar(name: "jiwoo", size: 62); Spacer(); PlayerAvatar(name: "maya", size: 62) }.frame(width: 320)
        }
        .frame(height: 196, alignment: .bottom).padding(.bottom, 4)
        .accessibilityElement(children: .ignore).accessibilityLabel("A beaten raid dragon between two wizards")
    }
}
