import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// Reads and writes spells + game state in the App Group.
/// Every process (app and extensions) goes through here.
enum Store {
    private static let spellsKey = "spells.v1"
    private static let stateKey = "state.v1"

    // MARK: Spells
    static func spells() -> [Spell] { load([Spell].self, spellsKey) ?? [] }
    static func saveSpells(_ spells: [Spell]) { save(spells, spellsKey) }
    static func spell(_ id: UUID) -> Spell? { spells().first { $0.id == id } }

    // MARK: Screen Time access
    enum Access { case on, off, unknown }
    /// The Screen Time extensions only run while access is on. The app and the widget can't tell at launch,
    /// so yesterday waits to be scored until the app knows. If access is off by then, nothing was sealed at midnight.
    nonisolated(unsafe) static var access: Access = {
        let id = Bundle.main.bundleIdentifier ?? ""
        return id == "com.example.spellbound" || id.hasSuffix(".widget") ? .unknown : .on
    }()

    // MARK: State
    static func state() -> GameState {
        let s = load(GameState.self, stateKey) ?? GameState()
        // Most reads change nothing and need no lock.
        if s.day == GameRules.dayKey(Date()) && s.weekKey == GameRules.weekKey(Date()) { return s }
        return SaveLock.run { settled() }
    }
    private static func settled() -> GameState {
        var s = load(GameState.self, stateKey) ?? GameState()
        var changed = settleDayIfNeeded(&s)
        if access == .unknown && s.day < GameRules.dayKey(Date()) { return s }   // yesterday first, then the new week
        let wk = GameRules.weekKey(Date())
        if s.weekKey != wk { s.weekKey = wk; s.weekDamage = 0; s.raidDamage = 0; changed = true }
        if changed { save(s, stateKey) }
        return s
    }
    static func save(_ s: GameState) {
        save(s, stateKey)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    @discardableResult
    static func update(_ body: (inout GameState) -> Void) -> GameState {
        SaveLock.run {
            var s = state()
            body(&s)
            save(s)
            return s
        }
    }

    static func reset() {
        AppGroup.defaults.removeObject(forKey: stateKey)
    }

    // MARK: Game actions (call inside `update`)
    static func dealDamage(_ n: Int, _ why: String, in s: inout GameState) {
        guard n > 0 else { return }
        s.bossHP -= n
        s.weekDamage += n
        s.totalDamage += n
        if s.clanName != nil { s.raidDamage += n }
        s.gold += max(1, n / 2)
        s.xp += max(1, n / 3)
        addLog("⚡ +\(n) damage · \(why)", in: &s)
        if s.bossHP <= 0 {
            let overflow = -s.bossHP
            let stageBefore = s.stage
            clearStage(in: &s)
            // Leftover damage carries into the next dragon (never more than one stage at a time).
            if s.stage != stageBefore && overflow > 0 { s.bossHP = max(1, s.bossHP - overflow) }
        }
    }

    /// A break from the all-day seal: the dragon heals a little.
    static func takeBreak(_ minutes: Int, in s: inout GameState) {
        s.breaksToday += 1
        s.breakMinutesToday += minutes
        let heal = GameRules.breakHeal(minutes)
        s.bossHP = min(s.dragon.hp, s.bossHP + heal)
        addLog("☕ \(minutes)-min break · dragon healed \(heal)", in: &s)
    }

    static func healDragon(_ n: Int, hurtPlayer: Int, _ why: String, in s: inout GameState) {
        s.bossHP = min(s.dragon.hp, s.bossHP + n)
        s.playerHP -= hurtPlayer
        addLog("💀 Dragon healed \(n) · \(why)", in: &s)
        if s.playerHP <= 0 {
            // Gentle faint: your wizard takes a nap, the dragon gets a little HP back. Nothing is lost forever.
            s.playerHP = GameRules.playerMaxHP
            let heal = Int(Double(s.dragon.hp) * GameRules.faintDragonHeal)
            s.bossHP = min(s.dragon.hp, s.bossHP + heal)
            addLog("😴 Your wizard took a nap. \(s.dragon.name) got \(heal) HP back.", in: &s)
        }
    }

    static func addLog(_ line: String, in s: inout GameState) {
        s.log.insert(line, at: 0)
        if s.log.count > 30 { s.log.removeLast(s.log.count - 30) }
    }

    private static func clearStage(in s: inout GameState) {
        // Free players stop at the free stage cap: the dragon stays at 1 HP until they go Pro.
        if !s.isPro && s.stage >= GameRules.freeStageCap {
            s.bossHP = 1
            addLog("🔒 Stage \(s.stage + 1) needs Spellbound Pro", in: &s)
            return
        }
        let beaten = s.dragon
        let today = GameRules.dayKey(Date())
        s.victories.append(Victory(stage: s.stage, name: beaten.name, days: max(1, GameRules.daysBetween(s.stageStartDay, today) + 1), date: today))
        s.stageStartDay = today
        let reward = beaten.hp / 6
        s.gold += reward
        s.xp += beaten.hp / 4
        s.stage += 1
        s.bossHP = s.dragon.hp
        s.playerHP = GameRules.playerMaxHP
        s.newDragonStage = s.stage
        addLog("👑 \(beaten.name) defeated! +\(reward) gold", in: &s)
    }

    // MARK: Midnight settlement
    /// When the date changes, score yesterday and start a fresh day. Returns true if it changed anything.
    @discardableResult
    static func settleDayIfNeeded(_ s: inout GameState, now: Date = Date()) -> Bool {
        let key = GameRules.dayKey(now)
        guard s.day != key else { return false }
        // An unreadable saved date would freeze the game forever: start today fresh.
        if GameRules.daysBetween("2000-01-01", s.day) == 0 && s.day != "2000-01-01" { s.day = key; s.today = [:]; return true }
        // The date went back (travel, or the clock was changed): never score the same day twice.
        if key < s.day {
            guard GameRules.daysBetween(key, s.day) > 1 else { return false }
            s.day = key
            return true
        }
        guard access != .unknown else { return false }
        let spells = spells().filter { !$0.isEmpty }   // a spell without apps protects nothing, so it earns nothing
        // A spell that broke and was deleted afterwards still counts as broken.
        let removed = s.today.filter { id, d in d.broken && !spells.contains { $0.id == id } }.count
        var r = DayResult(day: s.day)
        r.total = spells.count + removed
        r.breaks = s.breaksToday
        r.breakMinutes = s.breakMinutesToday
        let stageBefore = s.stage
        let goldBefore = s.gold, xpBefore = s.xp
        var kept: [Spell] = []
        var saved = 0
        for sp in spells {
            let d = s.today[sp.id] ?? SpellDay()
            if d.broken || access == .off { continue }
            kept.append(sp)
            if !sp.isMain && !sp.isCurfew { saved += max(0, sp.limitMinutes - d.usedMinutes) }
        }
        r.kept = kept.count
        if access == .off && !spells.isEmpty { r.accessOff = true }
        var dmg = 0.0
        if !kept.isEmpty {
            let avg = kept.map { GameRules.multiplier(stars: $0.stars) }.reduce(0, +) / Double(kept.count)
            dmg = Double(GameRules.dailyBase) * avg * (1 + GameRules.extraSpellBonus * Double(kept.count - 1))
            dmg += Double(min(GameRules.savedBonusCap, saved / 5 * GameRules.savedBonusPer5))
        }
        let nothingBroken = !spells.isEmpty && kept.count == r.total
        r.combo = nothingBroken && s.breaksToday == 0
        if r.combo { dmg *= GameRules.cleanDayMultiplier }
        r.damage = Int(dmg)
        if r.total > 0 {
            s.history[s.day] = DayLog(damage: r.damage, status: r.combo ? 2 : nothingBroken ? 1 : 0)
            if s.history.count > 120 { for k in s.history.keys.sorted().prefix(s.history.count - 120) { s.history[k] = nil } }
        }
        if nothingBroken { s.keptDays += 1 }
        s.streak = nothingBroken ? s.streak + 1 : 0
        s.bestStreak = max(s.bestStreak, s.streak)
        if nothingBroken, let bonus = GameRules.milestones[s.streak] {
            r.milestone = s.streak
            r.milestoneGold = bonus
            s.gold += bonus
            addLog("🏅 \(s.streak)-day streak! +\(bonus) gold", in: &s)
        }
        dealDamage(r.damage, r.combo ? "yesterday · clean day x1.5" : "yesterday's spells", in: &s)
        r.gold = s.gold - goldBefore
        r.xp = s.xp - xpBefore
        if s.stage != stageBefore { r.clearedStage = stageBefore }
        s.lastResult = r
        s.resultSeen = r.total == 0   // nothing to report on a day with no spells
        s.day = key
        s.today = [:]
        s.closeHitsToday = 0
        s.unlocksUsedToday = 0
        s.breaksToday = 0
        s.breakMinutesToday = 0
        return true
    }

    // MARK: JSON helpers
    private static func load<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        guard let data = AppGroup.defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    private static func save<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { AppGroup.defaults.set(data, forKey: key) }
    }
}
