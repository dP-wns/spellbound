import Foundation

struct DragonInfo {
    let stage: Int
    let name: String
    let hp: Int
    let tier: String
    let taunt: String
}

/// All game numbers in one place.
enum GameRules {
    static let playerMaxHP = 100

    // Shield / gate
    static let closeAppDamage = 15
    static let closeAppHitsPerDay = 3
    static let walkAwayDamage = 15

    // Breaking a limit
    static let overLimitHeal = 60
    static let overLimitPlayerDamage = 15

    // Emergency unlock (Riddle)
    static let unlocksPerDay = 1
    static let unlockMinutes = 15
    static let riddleHeal = 40
    static let riddlePlayerDamage = 20

    // Midnight settlement (v2)
    // daily = 100 × average spell strength × (+10% per extra spell) + unused-minutes bonus (max 30)
    // clean day (nothing broken, no breaks) = ×1.5. Leftover damage carries into the next dragon.
    static let dailyBase = 100
    static let extraSpellBonus = 0.10
    static let savedBonusPer5 = 2
    static let savedBonusCap = 30
    static let cleanDayMultiplier = 1.5
    static let firstSealHit = 50

    // All-day seal + breaks
    static let mainSealID = UUID(uuidString: "00000000-0000-0000-0000-00000000D0D0")!
    static let breakOptions = [5, 10, 30]
    /// Every break heals the dragon a little (bigger break = bigger heal).
    static func breakHeal(_ minutes: Int) -> Int { minutes <= 5 ? 8 : minutes <= 10 ? 15 : 40 }

    static let dragons: [DragonInfo] = [
        .init(stage: 1,  name: "Ember Hatchling", hp: 300,  tier: "baby",  taunt: "I just hatched and I already own your evenings."),
        .init(stage: 2,  name: "Soot Sprout",     hp: 400,  tier: "baby",  taunt: "Cough. Cough. One more Short won't hurt."),
        .init(stage: 3,  name: "Flicker",         hp: 500,  tier: "baby",  taunt: "Ooh, shiny notifications!"),
        .init(stage: 4,  name: "Cinder Pup",      hp: 650,  tier: "young", taunt: "Fetch! Your phone, I mean."),
        .init(stage: 5,  name: "Ash Fang",        hp: 750,  tier: "young", taunt: "My fangs are sharper than your focus."),
        .init(stage: 6,  name: "Blaze Tail",      hp: 850,  tier: "young", taunt: "Swipe up. Swipe up. Swipe up."),
        .init(stage: 7,  name: "Ember Whelp",     hp: 1000, tier: "young", taunt: "One more Reel? I'm getting stronger, little wizard."),
        .init(stage: 8,  name: "Cinder Drake",    hp: 1400, tier: "elder", taunt: "So you beat my little cousin? Cute."),
        .init(stage: 9,  name: "Smolder Wyrm",    hp: 1700, tier: "elder", taunt: "I have eaten a thousand bedtimes."),
        .init(stage: 10, name: "Magma King",      hp: 2500, tier: "boss",  taunt: "Kneel, wizard. Your screen time is my throne."),
    ]

    /// Stages past 10 loop the roster for now (new worlds come later).
    static func dragon(_ stage: Int) -> DragonInfo {
        let i = (max(stage, 1) - 1) % dragons.count
        return dragons[i]
    }

    static func stars(forLimit m: Int) -> Int {
        m == 0 ? 5 : m <= 15 ? 4 : m <= 30 ? 3 : m <= 60 ? 2 : 1
    }

    /// Stricter spells hit harder: 1★ = x1.0 … 5★ = x2.0
    static func multiplier(stars: Int) -> Double { 1.0 + Double(stars - 1) * 0.25 }

    // Free vs Pro
    static let freeSpellLimit = 1        // extra spells (presets) on top of the all-day seal
    static let freeStageCap = 5          // free players can fight stages 1–5

    // Streak milestones: days → bonus gold
    static let milestones: [Int: Int] = [3: 50, 7: 150, 14: 300, 30: 700, 60: 1500, 100: 3000]

    // Wizard ranks: earned by kept days (days with nothing broken). Never lost.
    static let ranks: [(days: Int, name: String, ko: String)] = [
        (0, "Apprentice", "견습 마법사"), (7, "Adept", "숙련 마법사"), (30, "Sorcerer", "대마법사"), (100, "Archmage", "현자")]
    static func rankIndex(keptDays: Int) -> Int { ranks.lastIndex { keptDays >= $0.days } ?? 0 }

    // Gentle faint: the dragon only gets a little HP back. No guilt, nothing lost forever.
    static let faintDragonHeal = 0.25

    /// Original wizard sayings, one per week.
    static let weeklySpells: [(text: String, by: String)] = [
        ("A dragon grows on the minutes you give it. Give it fewer.", "The Old Wizard"),
        ("The strongest spell is closing the app.", "Book of Seals, I"),
        ("Boredom is the door. Walk through it and you find your own mind.", "The Old Wizard"),
        ("You don't need more willpower. You need fewer open doors.", "Book of Seals, II"),
        ("Every time you walk away, somewhere a dragon sighs.", "Tavern saying"),
        ("Small seals, kept daily, defeat the largest dragons.", "Book of Seals, III"),
        ("Your attention is gold. Spend it like a wizard, not a gambler.", "The Old Wizard"),
        ("Rest is not a break from the fight. It is how the fight is won.", "Book of Seals, IV"),
        ("The scroll never ends. Your evening does.", "Tavern saying"),
        ("A clean day is a quiet victory. Quiet victories add up.", "The Old Wizard"),
        ("Look up. The world is the realm worth exploring.", "Book of Seals, V"),
        ("If you slip, don't scold. Seal again and smile.", "The Old Wizard"),
    ]
    static func weeklySpell(_ d: Date = Date()) -> (text: String, by: String) {
        let w = Calendar(identifier: .iso8601).component(.weekOfYear, from: d)
        return weeklySpells[w % weeklySpells.count]
    }

    static func daysBetween(_ a: String, _ b: String) -> Int {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"
        guard let x = f.date(from: a), let y = f.date(from: b) else { return 0 }
        return Calendar.current.dateComponents([.day], from: x, to: y).day ?? 0
    }

    // Weekly clan raid boss
    static let raidBossHP = 50_000

    static func weekKey(_ d: Date) -> String {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = .current
        let c = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: d)
        return "\(c.yearForWeekOfYear ?? 0)-W\(c.weekOfYear ?? 0)"
    }

    static func dayKey(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    /// "2026-12-24" as the start of that day.
    static func date(_ key: String) -> Date? {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"
        return f.date(from: key).map { Calendar.current.startOfDay(for: $0) }
    }

    static let hitTaunts = [
        "OW! You actually left?!",
        "Fine. FINE. I'll wait.",
        "That tickled. Open TikTok, I dare you.",
        "You're stronger than yesterday. I hate it.",
    ]
    static let healTaunts = [
        "Mmm, Reels. Thanks for the snack 😋",
        "Another scroll? Delicious.",
    ]
}
