# Spellbound (iOS) · v0.1

Developer notes: targets, running on a device, subscriptions.

## Targets
| Target | What it does |
|---|---|
| **Spellbound** | The app (Battle, Spellbook, Gate, Riddle, Result, New dragon, Me) |
| **SpellMonitor** | Background: counts usage checkpoints, seals apps at the limit, scores the day at midnight |
| **SpellShield** | The screen over a sealed app ("Instagram is sealed 🔒") |
| **SpellShieldAction** | The 2 shield buttons: Close app (+15 damage) / Emergency unlock (sends the Gate notification) |
| **SpellWidget** | Home-screen widget: current dragon, HP, streak, spells holding |
| **SpellReport** | Device Activity Report: real screen time, pickups and top apps shown on the Battle screen |

All four share `Shared/` (game rules, saved state in the App Group `group.com.example.spellbound`, Screen Time helpers).
Game numbers live in `Shared/GameRules.swift`.

## Run on your iPhone
1. Open `Spellbound.xcodeproj` in Xcode (Xcode → Settings → Accounts: be signed in).
2. Plug in the iPhone, turn on **Developer Mode** (Settings → Privacy & Security).
3. Pick the iPhone at the top, press ▶︎ Run. Signing is automatic with team YOUR_TEAM_ID.
4. In the app: Get started → Allow Screen Time access → Spells → Add a spell → pick Instagram → set 5 min → Seal.

Screen Time does not work in the simulator. There, use the 🪄 test menu on the Battle screen.

## Subscriptions (App Store Connect)
Create one subscription group "Spellbound Pro" with these product IDs:
| Product ID | Price | Notes |
|---|---|---|
| `com.example.spellbound.pro.yearly` | $39.99 / ₩49,000 per year | 3-day free trial (introductory offer) |
| `com.example.spellbound.pro.monthly` | $7.99 / ₩12,000 per month | no trial (shown on the paywall) |
| `com.example.spellbound.pro.weekly` | $6.99 per week | not shown; kept for price tests |
| `com.example.spellbound.pro.yearly.offer` | $23.99 / ₩29,000 per year | exit offer shown when the paywall is closed |
Until they exist, the paywall shows fallback prices and the 🧪 test-Pro switch (debug builds only).

Free plan: 1 spell, stages 1–5. Pro: unlimited spells, all stages, clan raid damage.

## Regenerating the project
Targets are defined in `tools/gen_project.py`. After adding a target, run `python3 tools/gen_project.py`.
New Swift files only need to be dropped into their folder (folders are synced automatically).

## Before the App Store
Apply for the **Family Controls (Distribution)** entitlement for all 4 bundle IDs:
https://developer.apple.com/contact/request/family-controls-distribution
