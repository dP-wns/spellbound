import Foundation
import DeviceActivity
import ManagedSettings
import FamilyControls

extension DeviceActivityName {
    static let daily = Self("daily")
}

/// Turning shields on/off. Each spell gets its own named settings store.
enum ShieldControl {
    static func store(for id: UUID) -> ManagedSettingsStore {
        ManagedSettingsStore(named: .init("spell-\(id.uuidString)"))
    }

    static func seal(_ spell: Spell) {
        let st = store(for: spell.id)
        let sel = spell.selection
        st.shield.applications = sel.applicationTokens.isEmpty ? nil : sel.applicationTokens
        st.shield.applicationCategories = sel.categoryTokens.isEmpty ? nil : .specific(sel.categoryTokens)
        st.shield.webDomains = sel.webDomainTokens.isEmpty ? nil : sel.webDomainTokens
    }

    static func unseal(_ id: UUID) { store(for: id).clearAllSettings() }

    /// Reads the shield back from iOS.
    static func isSealed(_ spell: Spell) -> Bool {
        let sh = store(for: spell.id).shield, sel = spell.selection
        return (sel.applicationTokens.isEmpty || sh.applications == sel.applicationTokens)
            && (sel.categoryTokens.isEmpty || sh.applicationCategories != nil)
            && (sel.webDomainTokens.isEmpty || sh.webDomains == sel.webDomainTokens)
    }

    /// Find which spell a blocked app belongs to.
    static func spell(for app: ApplicationToken) -> Spell? {
        Store.spells().first { $0.selection.applicationTokens.contains(app) }
    }
    static func spell(for web: WebDomainToken) -> Spell? {
        Store.spells().first { $0.selection.webDomainTokens.contains(web) }
    }
    static func spell(for cat: ActivityCategoryToken) -> Spell? {
        Store.spells().first { $0.selection.categoryTokens.contains(cat) }
    }
}

/// Daily usage monitoring: one schedule (00:00–23:59) with checkpoint events per spell.
enum Monitoring {
    private static let sep = "|"

    static func eventName(_ id: UUID, _ minute: Int) -> DeviceActivityEvent.Name {
        .init(["u", id.uuidString, String(minute)].joined(separator: sep))
    }

    static func parse(_ name: DeviceActivityEvent.Name) -> (id: UUID, minute: Int)? {
        let p = name.rawValue.components(separatedBy: sep)
        guard p.count == 3, p[0] == "u", let id = UUID(uuidString: p[1]), let m = Int(p[2]) else { return nil }
        return (id, m)
    }

    /// Minutes at which we get told about usage: every 10 min, 5 min before the limit, and the limit.
    static func checkpoints(limit: Int) -> [Int] {
        guard limit > 0 else { return [] }
        var s = Set(stride(from: 10, to: limit, by: 10))
        if limit > 5 { s.insert(limit - 5) }
        s.insert(limit)
        return s.sorted()
    }

    /// The daily monitor restarts only when the limits differ from what iOS is already counting,
    /// because a restart can set today's minute counters back to 0 (always, before iOS 17.4).
    static func start(_ spells: [Spell]) throws {
        applySeals(spells)   // seal first, so an error below can never leave apps open
        let center = DeviceActivityCenter()
        // Bedtime spells: one repeating schedule each. The monitor seals at start and unseals at end.
        // They restart only when something changed: a restart at night sends "Bedtime spell is on" again.
        let bedtimes = spells.filter { $0.isCurfew && !$0.isEmpty && $0.curfewLength >= Spell.shortestBedtime }
        let curfewNames = center.activities.filter { $0.rawValue.hasPrefix("curfew" + sep) }
        let text = bedtimes.map { "\($0.id.uuidString) \($0.curfewText)" }.sorted().joined(separator: "\n")
        if curfewNames.count != bedtimes.count || AppGroup.defaults.string(forKey: bedtimesKey) != text {
            AppGroup.defaults.set(text, forKey: bedtimesKey)
            center.stopMonitoring(curfewNames)
            for sp in bedtimes {
                let a = sp.curfewStart!, b = sp.curfewEnd!
                let sched = DeviceActivitySchedule(
                    intervalStart: DateComponents(hour: a / 60, minute: a % 60),
                    intervalEnd: DateComponents(hour: b / 60, minute: b % 60),
                    repeats: true)
                try? center.startMonitoring(curfewName(sp.id), during: sched)
            }
        }

        // Last, because iOS can refuse it: bedtimes above are already set by then.
        let wanted = limitsText(spells)
        if !center.activities.contains(.daily) || AppGroup.defaults.string(forKey: limitsKey) != wanted {
            // A limit that was already running this morning keeps today's minutes. A new, lowered or re-picked one starts fresh,
            // so it can never break because of use from before it existed.
            let before = (AppGroup.defaults.string(forKey: limitsKey) ?? "").components(separatedBy: "\n").compactMap(countedLimit)
            let sinceOld = AppGroup.defaults.dictionary(forKey: sinceKey) as? [String: String] ?? [:]
            let today = GameRules.dayKey(Date())
            var since: [String: String] = [:]
            for now in wanted.components(separatedBy: "\n").compactMap(countedLimit) {
                let same = before.contains { $0.id == now.id && $0.apps == now.apps && $0.minutes <= now.minutes }
                since[now.id] = same ? sinceOld[now.id] ?? today : today
            }
            AppGroup.defaults.removeObject(forKey: limitsKey)
            try startDaily(spells, center, keep: Set(since.filter { $0.value < today }.keys))
            AppGroup.defaults.set(since, forKey: sinceKey)
            AppGroup.defaults.set(wanted, forKey: limitsKey)
        }
    }

    private static let limitsKey = "monitoredLimits"
    private static let bedtimesKey = "monitoredBedtimes"
    /// Every daily limit as text: id, minutes and apps, always in the same order.
    private static func limitsText(_ spells: [Spell]) -> String {
        let json = JSONEncoder()
        json.outputFormatting = .sortedKeys   // same apps must always give the same text
        func ids<T: Encodable>(_ s: Set<T>) -> String {
            s.compactMap { try? json.encode([$0]).base64EncodedString() }.sorted().joined(separator: ",")
        }
        return spells.filter { !$0.isCurfew && $0.limitMinutes > 0 && !$0.isEmpty }
            .map { "\($0.id.uuidString) \($0.limitMinutes) \(ids($0.selection.applicationTokens)) \(ids($0.selection.categoryTokens)) \(ids($0.selection.webDomainTokens))" }
            .sorted().joined(separator: "\n")
    }

    /// The day each limit started counting, by spell id.
    private static let sinceKey = "limitsSince"
    /// Reads one line of `limitsText` back.
    private static func countedLimit(_ line: String) -> CountedLimit? {
        let p = line.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: false)
        guard p.count == 3, let m = Int(p[1]) else { return nil }
        return CountedLimit(id: String(p[0]), apps: String(p[2]), minutes: m)
    }
    private struct CountedLimit { var id: String, apps: String, minutes: Int }

    private static func startDaily(_ spells: [Spell], _ center: DeviceActivityCenter, keep: Set<String>) throws {
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for sp in spells where !sp.isCurfew && sp.limitMinutes > 0 && !sp.isEmpty {
            for m in checkpoints(limit: sp.limitMinutes) {
                let sel = sp.selection, at = DateComponents(minute: m)
                if #available(iOS 17.4, *) {
                    events[eventName(sp.id, m)] = DeviceActivityEvent(applications: sel.applicationTokens, categories: sel.categoryTokens,
                                                                      webDomains: sel.webDomainTokens, threshold: at, includesPastActivity: keep.contains(sp.id.uuidString))
                } else {
                    events[eventName(sp.id, m)] = DeviceActivityEvent(applications: sel.applicationTokens, categories: sel.categoryTokens,
                                                                      webDomains: sel.webDomainTokens, threshold: at)
                }
            }
        }
        center.stopMonitoring([.daily])
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true)
        try center.startMonitoring(.daily, during: schedule, events: events)
    }

    /// Seal whatever should be sealed right now: the all-day seal and 0-min spells always,
    /// broken spells until midnight, bedtime spells inside their window.
    /// During a break nothing changes: the end of the break calls this again.
    static func applySeals(_ spells: [Spell] = Store.spells()) {
        guard breakEndsAt == nil else { return }
        let today = Store.state().today
        for sp in spells {
            let sealNow = sp.isCurfew ? inCurfew(sp) : (sp.limitMinutes == 0 || today[sp.id]?.broken == true)
            if sealNow && !sp.isEmpty { ShieldControl.seal(sp) } else { ShieldControl.unseal(sp.id) }
        }
    }

    static let breakName = DeviceActivityName("break")

    /// A short break: unseal everything, re-seal after `minutes`.
    /// Three things can end it, whichever comes first: the early warning at `minutes`, `minutes` of actual use,
    /// and the end of the window at least 5 minutes later (Apple's shortest window is 15 min).
    /// The timer starts first. Apps open only if iOS accepted it, so they can never stay open by accident.
    static func startBreak(minutes: Int) throws {
        let cal = Calendar.current
        let now = Date()
        let window = max(minutes + 5, 15)
        let end = now.addingTimeInterval(Double(window) * 60)
        let warn = window - minutes
        let schedule = DeviceActivitySchedule(
            intervalStart: cal.dateComponents([.hour, .minute, .second], from: now),
            intervalEnd: cal.dateComponents([.hour, .minute, .second], from: end),
            repeats: false,
            warningTime: DateComponents(minute: warn))
        // Backup: usage checkpoints, in case iOS delivers the timer late.
        let sel = Store.spells().map(\.selection)
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for m in [minutes, minutes + 2, minutes + 4] {
            events[.init("break" + sep + String(m))] = DeviceActivityEvent(
                applications: sel.reduce(into: []) { $0.formUnion($1.applicationTokens) },
                categories: sel.reduce(into: []) { $0.formUnion($1.categoryTokens) },
                webDomains: sel.reduce(into: []) { $0.formUnion($1.webDomainTokens) },
                threshold: DateComponents(minute: m))
        }
        let center = DeviceActivityCenter()
        // Save the new end time first: stopping an older window sends an "ended" signal that must not end this break.
        AppGroup.defaults.set(now.addingTimeInterval(Double(minutes) * 60).timeIntervalSince1970, forKey: breakKey)
        center.stopMonitoring([breakName])
        do { try center.startMonitoring(breakName, during: schedule, events: events) }
        catch {
            AppGroup.defaults.removeObject(forKey: breakKey)
            applySeals()
            throw error
        }
        Store.spells().forEach { ShieldControl.unseal($0.id) }
    }

    static let breakKey = "breakEnds"

    /// True when a saved break should already be over but nothing sealed the apps again.
    static var breakOverdue: Bool { AppGroup.defaults.double(forKey: breakKey) > 0 && breakEndsAt == nil }

    static var breakEndsAt: Date? {
        let t = AppGroup.defaults.double(forKey: breakKey)
        guard t > 0 else { return nil }
        let left = t - Date().timeIntervalSince1970
        // No break is longer than 30 minutes. More than that means the clock was moved.
        return left > 0 && left < 31 * 60 ? Date(timeIntervalSince1970: t) : nil
    }

    static func endBreak() {
        AppGroup.defaults.removeObject(forKey: breakKey)
        DeviceActivityCenter().stopMonitoring([breakName])
        applySeals()
    }

    static func curfewName(_ id: UUID) -> DeviceActivityName { .init("curfew" + sep + id.uuidString) }
    static func curfewSpellID(_ activity: DeviceActivityName) -> UUID? {
        let p = activity.rawValue.components(separatedBy: sep)
        guard p.count == 2, p[0] == "curfew" else { return nil }
        return UUID(uuidString: p[1])
    }

    /// Is the clock inside this bedtime window right now? Handles windows across midnight (23:00–07:00).
    static func inCurfew(_ sp: Spell, now: Date = Date()) -> Bool {
        guard let a = sp.curfewStart, let b = sp.curfewEnd else { return false }
        let c = Calendar.current.dateComponents([.hour, .minute], from: now)
        let m = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        return a <= b ? (m >= a && m < b) : (m >= a || m < b)
    }

    static func stopAll(_ spells: [Spell]) {
        DeviceActivityCenter().stopMonitoring()
        spells.forEach { ShieldControl.unseal($0.id) }
    }

    /// Emergency unlock: remove the shield, and re-seal when a one-off 15-minute window ends.
    static func startUnlock(_ spell: Spell, minutes: Int = GameRules.unlockMinutes) throws {
        ShieldControl.unseal(spell.id)
        let cal = Calendar.current
        let now = Date()
        let end = now.addingTimeInterval(Double(max(minutes, 15)) * 60)
        let schedule = DeviceActivitySchedule(
            intervalStart: cal.dateComponents([.hour, .minute, .second], from: now),
            intervalEnd: cal.dateComponents([.hour, .minute, .second], from: end),
            repeats: false)
        try DeviceActivityCenter().startMonitoring(.init("unlock" + sep + spell.id.uuidString), during: schedule)
    }

    static func unlockSpellID(_ activity: DeviceActivityName) -> UUID? {
        let p = activity.rawValue.components(separatedBy: sep)
        guard p.count == 2, p[0] == "unlock" else { return nil }
        return UUID(uuidString: p[1])
    }
}
