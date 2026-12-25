import Foundation
import FamilyControls

/// One spell: a set of apps + either a daily limit, or a bedtime schedule (curfew).
struct Spell: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var limitMinutes: Int
    var selection = FamilyActivitySelection()
    /// Bedtime spell: sealed from `curfewStart` to `curfewEnd` (minutes after midnight). nil = daily-limit spell.
    var curfewStart: Int?
    var curfewEnd: Int?

    init(id: UUID = UUID(), name: String, limitMinutes: Int, selection: FamilyActivitySelection = .init(),
         curfewStart: Int? = nil, curfewEnd: Int? = nil) {
        self.id = id; self.name = name; self.limitMinutes = limitMinutes; self.selection = selection
        self.curfewStart = curfewStart; self.curfewEnd = curfewEnd
    }

    var isCurfew: Bool { curfewStart != nil && curfewEnd != nil }
    /// The all-day seal over the user's "dragon food" apps.
    var isMain: Bool { id == GameRules.mainSealID }
    var stars: Int { isCurfew ? 4 : GameRules.stars(forLimit: limitMinutes) }
    var isEmpty: Bool {
        selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty && selection.webDomainTokens.isEmpty
    }
    var curfewText: String {
        guard let a = curfewStart, let b = curfewEnd else { return "" }
        return "\(Spell.clock(a))–\(Spell.clock(b))"
    }
    /// Minutes from start to end, across midnight too. iOS refuses windows under 15 minutes.
    var curfewLength: Int {
        guard let a = curfewStart, let b = curfewEnd else { return 0 }
        return (b - a + 1440) % 1440
    }
    static let shortestBedtime = 15
    static func clock(_ m: Int) -> String { String(format: "%02d:%02d", (m / 60) % 24, m % 60) }

    // Tolerant decoding: new fields can be added without losing saved spells.
    enum CodingKeys: String, CodingKey { case id, name, limitMinutes, selection, curfewStart, curfewEnd }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Spell"
        limitMinutes = try c.decodeIfPresent(Int.self, forKey: .limitMinutes) ?? 30
        selection = try c.decodeIfPresent(FamilyActivitySelection.self, forKey: .selection) ?? .init()
        curfewStart = try c.decodeIfPresent(Int.self, forKey: .curfewStart)
        curfewEnd = try c.decodeIfPresent(Int.self, forKey: .curfewEnd)
    }
}

/// How a spell is doing today.
struct SpellDay: Codable, Equatable {
    var usedMinutes = 0
    var broken = false
}

/// One finished day, for the 7-day strip and the weekly chart.
/// status: 2 = clean day (nothing broken, no breaks), 1 = kept (breaks taken), 0 = something broken.
struct DayLog: Codable, Equatable {
    var damage = 0
    var status = 0
}

/// A defeated dragon, for the victories wall.
struct Victory: Codable, Equatable, Identifiable {
    var stage: Int
    var name: String
    var days: Int
    var date: String
    var id: String { "\(stage)-\(date)" }
}

/// Summary shown on the midnight result screen.
struct DayResult: Codable, Equatable {
    var day: String
    var damage = 0
    var healed = 0
    var combo = false
    var kept = 0
    var total = 0
    var gold = 0
    var xp = 0
    var clearedStage: Int?
    var milestone: Int?        // streak milestone reached (3, 7, 14, 30…)
    var milestoneGold = 0
    var breaks = 0
    var breakMinutes = 0
    var accessOff: Bool?       // Screen Time access was off, so nothing was sealed (optional: older saves lack it)
}

/// The whole game, saved in the App Group so extensions can change it too.
struct GameState: Codable, Equatable {
    var stage = 1
    var bossHP = GameRules.dragon(1).hp
    var playerHP = GameRules.playerMaxHP
    var gold = 0
    var xp = 0
    var streak = 0
    var bestStreak = 0
    var day = GameRules.dayKey(Date())
    var today: [UUID: SpellDay] = [:]
    var closeHitsToday = 0
    var unlocksUsedToday = 0
    var log: [String] = []
    var lastResult: DayResult?
    var resultSeen = true
    var newDragonStage: Int?
    var weekKey = GameRules.weekKey(Date())
    var weekDamage = 0
    var totalDamage = 0
    var isPro = false
    var clanName: String?
    var clanCode: String?
    var raidDamage = 0
    var breaksToday = 0
    var breakMinutesToday = 0
    var firstSealDone = false
    var history: [String: DayLog] = [:]
    var keptDays = 0
    var stageStartDay = GameRules.dayKey(Date())
    var victories: [Victory] = []
    var lastOpenDay = GameRules.dayKey(Date())

    var dragon: DragonInfo { GameRules.dragon(stage) }

    init() {}

    enum CodingKeys: String, CodingKey {
        case stage, bossHP, playerHP, gold, xp, streak, bestStreak, day, today, closeHitsToday, unlocksUsedToday, log,
             lastResult, resultSeen, newDragonStage, weekKey, weekDamage, totalDamage, isPro, clanName, clanCode, raidDamage,
             breaksToday, breakMinutesToday, firstSealDone, history, keptDays, stageStartDay, victories, lastOpenDay
    }
    // Tolerant decoding: older saves keep working when fields are added.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let def = GameState()
        stage = try c.decodeIfPresent(Int.self, forKey: .stage) ?? def.stage
        bossHP = try c.decodeIfPresent(Int.self, forKey: .bossHP) ?? GameRules.dragon(stage).hp
        playerHP = try c.decodeIfPresent(Int.self, forKey: .playerHP) ?? def.playerHP
        gold = try c.decodeIfPresent(Int.self, forKey: .gold) ?? 0
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        streak = try c.decodeIfPresent(Int.self, forKey: .streak) ?? 0
        bestStreak = try c.decodeIfPresent(Int.self, forKey: .bestStreak) ?? streak
        day = try c.decodeIfPresent(String.self, forKey: .day) ?? def.day
        today = try c.decodeIfPresent([UUID: SpellDay].self, forKey: .today) ?? [:]
        closeHitsToday = try c.decodeIfPresent(Int.self, forKey: .closeHitsToday) ?? 0
        unlocksUsedToday = try c.decodeIfPresent(Int.self, forKey: .unlocksUsedToday) ?? 0
        log = try c.decodeIfPresent([String].self, forKey: .log) ?? []
        lastResult = try c.decodeIfPresent(DayResult.self, forKey: .lastResult)
        resultSeen = try c.decodeIfPresent(Bool.self, forKey: .resultSeen) ?? true
        newDragonStage = try c.decodeIfPresent(Int.self, forKey: .newDragonStage)
        weekKey = try c.decodeIfPresent(String.self, forKey: .weekKey) ?? def.weekKey
        weekDamage = try c.decodeIfPresent(Int.self, forKey: .weekDamage) ?? 0
        totalDamage = try c.decodeIfPresent(Int.self, forKey: .totalDamage) ?? 0
        isPro = try c.decodeIfPresent(Bool.self, forKey: .isPro) ?? false
        clanName = try c.decodeIfPresent(String.self, forKey: .clanName)
        clanCode = try c.decodeIfPresent(String.self, forKey: .clanCode)
        raidDamage = try c.decodeIfPresent(Int.self, forKey: .raidDamage) ?? 0
        breaksToday = try c.decodeIfPresent(Int.self, forKey: .breaksToday) ?? 0
        breakMinutesToday = try c.decodeIfPresent(Int.self, forKey: .breakMinutesToday) ?? 0
        firstSealDone = try c.decodeIfPresent(Bool.self, forKey: .firstSealDone) ?? false
        history = try c.decodeIfPresent([String: DayLog].self, forKey: .history) ?? [:]
        keptDays = try c.decodeIfPresent(Int.self, forKey: .keptDays) ?? 0
        stageStartDay = try c.decodeIfPresent(String.self, forKey: .stageStartDay) ?? def.stageStartDay
        victories = try c.decodeIfPresent([Victory].self, forKey: .victories) ?? []
        lastOpenDay = try c.decodeIfPresent(String.self, forKey: .lastOpenDay) ?? def.lastOpenDay
    }
}
