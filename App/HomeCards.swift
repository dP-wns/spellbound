import SwiftUI
import FamilyControls

/// "Your first day" checklist on the battle screen.
struct FirstDayChecklist: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @AppStorage("triedGate") private var triedGate = false
    @AppStorage("widgetTipSeen") private var widgetTip = false
    @AppStorage("checklistHidden") private var hidden = false
    @State private var open = true
    @State private var howTo: String?

    private var items: [(String, String, Bool, String?)] {
        [("lock.shield.fill", "Your seal is on", !(game.mainSeal?.isEmpty ?? true), nil),
         ("hand.tap.fill", "Try opening a sealed app", triedGate, "gate"),
         ("square.grid.2x2.fill", "Add the dragon widget", widgetTip, "widget"),
         ("map.fill", "Peek at the world map", UserDefaults.standard.bool(forKey: "mapSeen"), nil)]
    }

    var body: some View {
        let done = items.filter(\.2).count
        if !hidden && done < items.count {
            VStack(alignment: .leading, spacing: 12) {
                Button { withAnimation { open.toggle() } } label: {
                    HStack {
                        Text("Your first day").font(AppFont.text(ts(17), .bold))
                        Spacer()
                        Text("\(done) of \(items.count) done").font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
                        Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: ts(13), weight: .bold)).foregroundStyle(Color.muted)
                    }
                }
                .buttonStyle(.plain)
                if open {
                    ForEach(items, id: \.1) { icon, title, ok, how in
                        HStack(spacing: 12) {
                            Image(systemName: icon).font(.system(size: ts(15), weight: .semibold)).foregroundStyle(ok ? Color.good : Color.fire2)
                                .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 10).fill((ok ? Color.good : Color.fire).opacity(0.14)))
                            Text(title).font(AppFont.text(ts(15), .semibold)).strikethrough(ok).foregroundStyle(ok ? Color.muted : Color.ink)
                            Spacer()
                            if ok { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.good) }
                            else if let how {
                                Button("Show me") { howTo = how }
                                    .font(AppFont.text(ts(13), .bold)).foregroundStyle(Color.onFire)
                                    .padding(.horizontal, 12).padding(.vertical, 6).background(Capsule().fill(Color.fire2))
                            }
                        }
                    }
                    Button("Hide checklist") { hidden = true }.font(AppFont.text(ts(12))).foregroundStyle(Color.muted)
                }
            }
            .frosted()
            .sheet(item: Binding(get: { howTo.map { HowTo(id: $0) } }, set: { howTo = $0?.id })) { h in
                howToSheet(h.id).presentationDetents([.medium])
            }
        }
    }

    private struct HowTo: Identifiable { let id: String }

    @ViewBuilder private func howToSheet(_ id: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if id == "gate" {
                Text("Try opening a sealed app").font(AppFont.text(ts(22), .heavy))
                step(1, "Go to your Home Screen")
                step(2, "Open one of your dragon-food apps (like Instagram)")
                step(3, "Tap **Take a break** on the dragon screen, then the notification")
                step(4, "Beat the challenge, or walk away for a free hit")
                Button("Got it") { triedGate = true; howTo = nil }.buttonStyle(ChunkyButton()).padding(.top, 6)
            } else {
                Text("Add the dragon widget").font(AppFont.text(ts(22), .heavy))
                step(1, "Press and hold an empty spot on your Home Screen")
                step(2, "Tap **Edit**, then **Add Widget**")
                step(3, "Search **Spellbound** and pick a size")
                Button("Done") { widgetTip = true; howTo = nil }.buttonStyle(ChunkyButton()).padding(.top, 6)
            }
        }
        .padding(22).frame(maxHeight: .infinity, alignment: .top)
        .background(Color.bg.ignoresSafeArea()).preferredColorScheme(.light)
    }

    private func step(_ n: Int, _ t: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)").font(AppFont.text(ts(14), .heavy)).foregroundStyle(Color.onFire)
                .frame(width: 26, height: 26).background(Circle().fill(Color.fire2))
            AppFont.rich(t, ts(16))
        }
    }
}

/// Shown while a break is running.
struct BreakBanner: View {
    @EnvironmentObject var game: GameModel
    var body: some View {
        if let end = game.breakEnds {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                let left = max(0, Int(end.timeIntervalSince(ctx.date)))
                HStack(spacing: 12) {
                    Text("☕").font(AppFont.text(ts(26)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("On a break").font(AppFont.text(ts(16), .bold))
                        Text(String(format: "Apps seal again in %d:%02d", left / 60, left % 60)).font(AppFont.text(ts(13)).monospacedDigit()).foregroundStyle(Color.muted)
                    }
                    Spacer()
                    Button("End now") { game.endBreakNow() }
                        .font(AppFont.text(ts(13), .bold)).foregroundStyle(Color.onFire)
                        .padding(.horizontal, 12).padding(.vertical, 7).background(Capsule().fill(Color.fire2))
                }
                .frosted(radius: 20, pad: 14)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.mana.opacity(0.5), lineWidth: 1.5))
            }
        }
    }
}

/// The all-day seal card at the top of the Spellbook.
struct SealCard: View {
    @EnvironmentObject var game: GameModel
    @State private var picking = false
    @State private var sel = FamilyActivitySelection()

    var body: some View {
        let seal = game.mainSeal
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "lock.shield.fill").font(.system(size: ts(22))).foregroundStyle(Color.fire2)
                    .frame(width: 46, height: 46).background(RoundedRectangle(cornerRadius: 13).fill(Color.fire.opacity(0.15)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("All-day seal").font(AppFont.text(ts(18), .bold))
                    Text(seal == nil ? "Not set up yet" : "\(game.state.breaksToday) break\(game.state.breaksToday == 1 ? "" : "s") today")
                        .font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
                }
                Spacer()
                if seal != nil {
                    let onBreak = game.breakEnds != nil
                    HStack(spacing: 5) {
                        Circle().fill(onBreak ? Color.mana : Color.good).frame(width: 7, height: 7)
                        Text(onBreak ? "On break" : "Active").font(AppFont.text(ts(13), .bold))
                    }
                    .foregroundStyle(onBreak ? Color.mana : Color.good)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill((onBreak ? Color.mana : Color.good).opacity(0.14)))
                }
            }
            if let seal, !seal.isEmpty {
                HStack(spacing: 10) {
                    ForEach(Array(seal.selection.applicationTokens.prefix(7)), id: \.self) { t in
                        Label(t).labelStyle(.iconOnly).scaleEffect(1.4).frame(width: 36, height: 36)
                    }
                    ForEach(Array(seal.selection.categoryTokens.prefix(3)), id: \.self) { t in
                        Label(t).labelStyle(.iconOnly).scaleEffect(1.4).frame(width: 36, height: 36)
                    }
                    Spacer(minLength: 0)
                }
            }
            Button { sel = game.foodList; picking = true } label: {
                Label(seal == nil ? "Pick your dragon-food apps" : "Edit apps", systemImage: seal == nil ? "plus" : "pencil")
                    .font(AppFont.text(ts(15), .bold)).foregroundStyle(Color.brand)
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.brand.opacity(0.1)))
            }
            .buttonStyle(.plain)
        }
        .floatCard()
        .familyActivityPicker(isPresented: $picking, selection: $sel)
        .onChange(of: picking) { _, open in if !open { game.setFoodList(sel) } }
    }
}
