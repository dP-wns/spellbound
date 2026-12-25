import SwiftUI
import Combine
import FamilyControls
import UserNotifications

/// The app's view of the shared game. Extensions change the same data in the background,
/// so we reload whenever the app comes to the front.
@MainActor
final class GameModel: ObservableObject {
    @Published var state = Store.state()
    @Published var spells = Store.spells()
    @Published var authorized = AuthorizationCenter.shared.authorizationStatus == .approved
    @Published var lastError: String?

    /// iOS reports access as "not determined" for a moment at launch, so listen for the real answer.
    private var accessWatch: AnyCancellable?
    init() {
        accessWatch = AuthorizationCenter.shared.$authorizationStatus
            .removeDuplicates().dropFirst().receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.reload() }
    }

    func reload() {
        if Monitoring.breakOverdue { Monitoring.endBreak() }   // iOS missed the end of a break
        breakEnds = Monitoring.breakEndsAt
        authorized = AuthorizationCenter.shared.authorizationStatus == .approved
        checkAccess()
        state = Store.state()
        spells = Store.spells()
        if !spells.isEmpty { applyMonitoring() }   // repairs missing seals or timers, safe to repeat
        checkSeal()
        shareForTimeWon()
    }

    /// Yesterday is scored only when we know if Screen Time access is on. "Off" must last 5 seconds in front of the user,
    /// because iOS says it for a moment at every launch.
    private var accessCheck: Task<Void, Never>?
    private func checkAccess() {
        accessCheck?.cancel()
        if authorized { Store.access = .on; return }
        guard Store.access != .off else { return }
        Store.access = .unknown
        accessCheck = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, let self, UIApplication.shared.applicationState == .active,
                  AuthorizationCenter.shared.authorizationStatus != .approved else { return }
            Store.access = .off
            self.state = Store.state()
        }
    }

    /// The report extension needs two facts for "Time won back": the day of the first seal and the guess from setup.
    private func shareForTimeWon() {
        let d = AppGroup.defaults
        if d.string(forKey: TimeWon.startKey) == nil, spells.contains(where: { !$0.isEmpty }) {
            d.set(state.history.keys.min() ?? GameRules.dayKey(Date()), forKey: TimeWon.startKey)
        }
        let guess = UserDefaults.standard.double(forKey: ScrollGoal.hoursKey)
        if guess > 0 { d.set(guess, forKey: TimeWon.guessKey) }
    }

    @Published var sealStatus = SealStatus.noApps
    private func checkSeal() {
        guard let seal = mainSeal, !seal.isEmpty else { sealStatus = .noApps; return }
        if breakEnds != nil { sealStatus = .onBreak; return }
        sealStatus = authorized && ShieldControl.isSealed(seal) ? .working : .broken
    }
    func fixSeal() async {
        if authorized { reload() } else { await requestAccess() }
    }

    func requestAccess() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            lastError = nil
        } catch {
            lastError = "Screen Time access failed: \(error.localizedDescription)"
        }
        reload()
        // Setup has its own notification page. People who skipped it are asked here, once.
        if authorized && UserDefaults.standard.bool(forKey: "onboarded") { await requestNotifications() }
    }

    func requestNotifications() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    var isPro: Bool { state.isPro }
    /// Free plan: the all-day seal + 1 extra spell. Pro: unlimited.
    var canAddSpell: Bool { isPro || extraSpells.count < GameRules.freeSpellLimit }

    // MARK: All-day seal ("dragon food" apps)
    var mainSeal: Spell? { spells.first { $0.isMain } }
    var extraSpells: [Spell] { spells.filter { !$0.isMain } }
    var foodList: FamilyActivitySelection { mainSeal?.selection ?? FamilyActivitySelection() }

    /// Save the apps the user picked in onboarding (or edited later) as the all-day seal.
    func setFoodList(_ sel: FamilyActivitySelection) {
        guard sel != foodList else { return }   // picker closed without changes
        var seal = mainSeal ?? Spell(id: GameRules.mainSealID, name: "🔒 All-day seal", limitMinutes: 0)
        seal.selection = sel
        if let i = spells.firstIndex(where: { $0.isMain }) { spells[i] = seal } else { spells.insert(seal, at: 0) }
        persistSpells()
        if !state.firstSealDone && !seal.isEmpty {
            act { s in s.firstSealDone = true; Store.dealDamage(GameRules.firstSealHit, "first seal cast!", in: &s) }
        }
    }

    // MARK: Breaks
    @Published var breakEnds: Date? = Monitoring.breakEndsAt
    /// Days since the app was last opened (for the kind "Welcome back" card).
    @Published var welcomeBackGap = 0
    func markOpened() {
        let today = GameRules.dayKey(Date())
        let gap = GameRules.daysBetween(state.lastOpenDay, today)
        if gap >= 2 { welcomeBackGap = gap }
        if state.lastOpenDay != today { act { $0.lastOpenDay = today } }
    }
    /// Today's live status for the 7-day strip: 2 clean so far, 1 breaks taken, 0 something broken.
    var todayStatus: Int? {
        if state.today.values.contains(where: \.broken) { return 0 }   // also a spell that was deleted after it broke
        guard spells.contains(where: { !$0.isEmpty }) else { return nil }
        return state.breaksToday == 0 ? 2 : 1
    }
    var rankIndex: Int { GameRules.rankIndex(keptDays: state.keptDays) }
    var rankName: String { GameRules.ranks[rankIndex].name }
    /// Returns false if iOS refused the timer. Then the apps stay sealed and the dragon does not heal.
    @discardableResult
    func takeBreak(_ minutes: Int) -> Bool {
        do { try Monitoring.startBreak(minutes: minutes) }
        catch {
            #if !targetEnvironment(simulator)
            lastError = "Break failed: \(error.localizedDescription)"
            return false
            #endif
        }
        breakEnds = Monitoring.breakEndsAt
        // Update the screen (and the seals) when the break ends while the app is open.
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(minutes) * 60 + 1) { [weak self] in self?.reload() }
        act { Store.takeBreak(minutes, in: &$0) }
        checkSeal()
        return true
    }
    func endBreakNow() { Monitoring.endBreak(); breakEnds = nil; checkSeal() }

    // MARK: Spells
    func save(_ spell: Spell) {
        let isFirst = spells.isEmpty
        if let i = spells.firstIndex(where: { $0.id == spell.id }) { spells[i] = spell } else { spells.append(spell) }
        persistSpells()
        _ = isFirst
    }
    func delete(_ spell: Spell) {
        ShieldControl.unseal(spell.id)
        spells.removeAll { $0.id == spell.id }
        persistSpells()
    }
    private func persistSpells() {
        Store.saveSpells(spells)
        applyMonitoring()
        checkSeal()
        shareForTimeWon()
    }
    func applyMonitoring() {
        guard authorized else { return }
        do { try Monitoring.start(spells); lastError = nil }
        catch { lastError = "Couldn't start monitoring: \(error.localizedDescription)" }
    }

    // MARK: Game actions
    func act(_ body: (inout GameState) -> Void) { state = Store.update(body) }

    /// Free hits left today, shared with "Close app" on Apple's shield screen.
    var freeHitsLeft: Int { max(0, GameRules.closeAppHitsPerDay - state.closeHitsToday) }

    /// Returns the damage dealt: 0 when today's free hits are used up.
    @discardableResult
    func walkAway() -> Int {
        guard freeHitsLeft > 0 else { return 0 }
        act { s in
            s.closeHitsToday += 1
            Store.dealDamage(GameRules.walkAwayDamage, "Walked away from the gate", in: &s)
        }
        return GameRules.walkAwayDamage
    }

    func markResultSeen() { act { $0.resultSeen = true } }
    func dismissNewDragon() { act { $0.newDragonStage = nil } }

    // MARK: Test tools (simulator has no Screen Time, so these fake the events)
    func testHit() { act { Store.dealDamage(12, "5 min away (test)", in: &$0) } }
    func testBreak() {
        act { s in
            if let sp = spells.first {
                var d = s.today[sp.id] ?? SpellDay(); d.broken = true; d.usedMinutes = sp.limitMinutes; s.today[sp.id] = d
            }
            Store.healDragon(GameRules.overLimitHeal, hurtPlayer: GameRules.overLimitPlayerDamage, "limit broken (test)", in: &s)
        }
    }
    func testMidnight() {
        Store.access = .on   // the simulator never has access
        act { $0.day = "2000-01-01" }
        reload()
    }
    func testBigHit() { act { Store.dealDamage(state.bossHP, "finishing blow (test)", in: &$0) } }
    func testReset() { Store.reset(); reload() }

    /// Debug only: fill a week of history, two victories and a rank, to preview the screens.
    /// Screenshots: yesterday's hit finished the dragon before this one.
    func testCleared() {
        var r = DayResult(day: ""); r.damage = 240; r.kept = 2; r.total = 2; r.combo = true; r.gold = 83; r.xp = 60; r.clearedStage = max(1, state.stage - 1)
        if ProcessInfo.processInfo.arguments.contains("-accessOff") { r = DayResult(day: ""); r.total = 2; r.accessOff = true }
        act { $0.lastResult = r }
    }
    func testDemo() {
        act { s in
            let cal = Calendar.current
            for back in 1...6 {
                let d = cal.date(byAdding: .day, value: -back, to: Date())!
                s.history[GameRules.dayKey(d)] = DayLog(damage: [300, 210, 0, 300, 180, 300][back - 1], status: [2, 1, 0, 2, 1, 2][back - 1])
            }
            s.keptDays = 12; s.streak = 3; s.bestStreak = 5
            s.victories = [Victory(stage: 1, name: "Ember Hatchling", days: 2, date: "2026-12-14"),
                           Victory(stage: 2, name: "Soot Sprout", days: 3, date: "2026-12-17")]
            s.stage = 3; s.bossHP = 310; s.gold = 820; s.xp = 640
            let chapter = UserDefaults.standard.integer(forKey: "chapter")   // screenshots: -chapter 12
            if chapter > 0 { s.stage = chapter; s.bossHP = s.dragon.hp / 2 }
            s.lastOpenDay = GameRules.dayKey(cal.date(byAdding: .day, value: -3, to: Date())!)
        }
        markOpened()
    }

    // MARK: Clan (local until the online server exists)
    func createClan(_ name: String) {
        let code = String((0..<6).map { _ in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".randomElement()! })
        act { $0.clanName = name.isEmpty ? "My Clan" : name; $0.clanCode = code; $0.raidDamage = 0 }
    }
    func joinClan(code: String) {
        let c = code.uppercased().trimmingCharacters(in: .whitespaces)
        guard c.count >= 4 else { return }
        act { $0.clanName = "Clan \(c.prefix(4))"; $0.clanCode = c; $0.raidDamage = 0 }
    }
    func leaveClan() { act { $0.clanName = nil; $0.clanCode = nil; $0.raidDamage = 0 } }
}
