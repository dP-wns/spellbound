import DeviceActivity
import Foundation

/// Runs in the background when usage checkpoints are hit or the day starts/ends.
class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        if Monitoring.breakOverdue { finishBreak() }   // any signal repairs a missed break end
        if let id = Monitoring.curfewSpellID(activity), let sp = Store.spell(id) {
            guard Monitoring.breakEndsAt == nil else { return }   // the end of the break seals bedtime apps too
            ShieldControl.seal(sp)
            Notify.send("🌙 Bedtime spell is on", "\(sp.name) is sealed until \(Spell.clock(sp.curfewEnd ?? 0)). Sleep well, wizard.")
            return
        }
        guard activity == .daily else { return }
        // Reading the state scores yesterday and starts a fresh day.
        let s = Store.state()
        // This signal also arrives when monitoring restarts mid-day, so spells broken today must stay sealed.
        Monitoring.applySeals()
        if let r = s.lastResult, !s.resultSeen {
            Notify.send("Your daily result is in ⚔️",
                        "You dealt \(r.damage) damage yesterday. Open to see it.", route: "result")
        }
    }

    // 5/10-minute breaks end on the early warning of a 15-minute window.
    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
        if activity == Monitoring.breakName { finishBreak() }
    }

    private func finishBreak() {
        guard AppGroup.defaults.double(forKey: Monitoring.breakKey) > 0 else { return }
        // More than a minute left means this signal belongs to an older break.
        if let ends = Monitoring.breakEndsAt, ends.timeIntervalSinceNow >= 60 { return }
        AppGroup.defaults.removeObject(forKey: Monitoring.breakKey)
        Monitoring.applySeals()
        Notify.send("Your break is over 🔒", "Your apps are sealed again. The dragon is watching.")
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        if activity == Monitoring.breakName { finishBreak(); return }
        if Monitoring.breakOverdue { finishBreak() }
        if let id = Monitoring.curfewSpellID(activity), let sp = Store.spell(id) {
            // Editing a spell at night also sends this signal. Unseal only if bedtime is really over (or within 90 s of it).
            if sp.isCurfew && !Monitoring.inCurfew(sp, now: Date().addingTimeInterval(90)) { ShieldControl.unseal(id) }
            return
        }
        // End of an emergency unlock window: seal the app again (bedtime spells only if still in the window).
        guard let id = Monitoring.unlockSpellID(activity), let sp = Store.spell(id) else { return }
        if sp.isCurfew && !Monitoring.inCurfew(sp) { return }
        ShieldControl.seal(sp)
        Notify.send("The gate is sealed again 🔒", "\(sp.name) is locked. The dragon is watching.")
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        if activity == Monitoring.breakName || Monitoring.breakOverdue { finishBreak() }
        guard let hit = Monitoring.parse(event), let sp = Store.spell(hit.id) else { return }
        var justBroke = false
        Store.update { s in
            var d = s.today[sp.id] ?? SpellDay()
            d.usedMinutes = max(d.usedMinutes, hit.minute)
            if hit.minute >= sp.limitMinutes && !d.broken {
                d.broken = true
                justBroke = true
                Store.healDragon(GameRules.overLimitHeal, hurtPlayer: GameRules.overLimitPlayerDamage,
                                 "\(sp.name) limit broken", in: &s)
            }
            s.today[sp.id] = d
        }
        if justBroke && Monitoring.breakEndsAt != nil {
            Notify.send("\(sp.name) hit its limit", "It gets sealed when your break ends.")
        } else if justBroke {
            ShieldControl.seal(sp)
            Notify.send("\(sp.name) is sealed 🔒", GameRules.healTaunts.randomElement() ?? "The dragon healed.")
        } else if hit.minute == sp.limitMinutes - 5 {
            Notify.send("5 min left on \(sp.name)", "Tick tock, wizard. I can smell the scroll.")
        }
    }
}
