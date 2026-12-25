# Spellbound 🐉 — Stop scrolling. Starve the dragon.

**Spellbound** turns cutting screen time into a game you can actually win.
You seal the apps that eat your time. A dragon guards them. Every time you walk away instead of scrolling, you hit the dragon. Keep your seal all day and your spells strike at midnight.

Built for **GenHacks 2026** (Open track).

## How it works
1. **Connect Screen Time.** Spellbound uses Apple's Screen Time API. Your data never leaves your phone.
2. **Seal your apps.** Pick the apps (or whole categories) that take your time. They stay sealed all day.
3. **Face the dragon.** Open a sealed app and you meet the dragon instead. Walk away and you hit it for 15 damage.
4. **Earn a break.** Need the app? Beat a short challenge for a 5, 10 or 30-minute break. Every break heals the dragon a little.
5. **Midnight strike.** Each night your spells deal damage. A clean day (no breaks) hits ×1.5 harder.
6. **Progress.** Drain a dragon's HP to zero and a stronger one rises: 10 dragons, a world map, wizard ranks you never lose, and a "time won back" page.

Ready-made spells cover social media, short videos, games, shopping, webtoons, bedtime and exam days.

## Tech
- **SwiftUI** app (iOS 17+), no third-party libraries
- **FamilyControls** (pick apps), **ManagedSettings** (seal them), **DeviceActivity** (usage checkpoints and midnight scoring in a background extension)
- **Shield** + **Shield Action** extensions: the screen over a sealed app and its buttons
- **Device Activity Report** extension: real screen time, pickups and top apps, shown inside the app
- **WidgetKit**: home and lock screen widgets
- **App Groups** to share game state between the app and its 5 extensions
- **StoreKit 2** for the optional Pro plan

| Folder | What's inside |
|---|---|
| `App/` | The app: battle, gate, spellbook, challenges, map, results, profile |
| `Shared/` | Game rules (`GameRules.swift`), saved state, Screen Time helpers |
| `Monitor/` | DeviceActivity monitor: seals at limits, scores the day at midnight |
| `Shield/`, `ShieldAction/` | The sealed-app screen and its buttons |
| `Report/` | Screen time report shown in the app |
| `Widget/` | Widgets |

## Run it
Open `Spellbound.xcodeproj` in Xcode 26, set your own team and bundle ID prefix (`com.example.spellbound` is a placeholder), and run on an iPhone. Screen Time does not work in the Simulator; there, debug builds have a test menu on the battle screen. More in [BUILD.md](BUILD.md).

## How it was made
I came up with the idea, the game design, the rules and the look, and test it on my own iPhone. I wrote the code with **Claude Code** (an AI coding assistant) and review the changes myself.
