import SwiftUI
import UserNotifications

/// Paywall + the 40% exit offer when the user taps ✕.
struct PaywallView: View {
    @EnvironmentObject var store: StoreManager
    @EnvironmentObject var game: GameModel
    @Environment(\.dismiss) private var dismiss
    @State private var plan = StoreManager.yearly
    @State private var offer = false
    @State private var offerLeft = 299
    @State private var timer: Timer?
    @State private var page = 0
    @State private var muted = false   // notifications are switched off for Spellbound
    @Environment(\.scenePhase) private var phase
    @AppStorage(ScrollGoal.hoursKey) private var guess = 0.0

    var body: some View {
        Group { if page == 0 { reminder } else { plans } }.foregroundStyle(Color.ink)
        #if DEBUG
            .onAppear { if ProcessInfo.processInfo.arguments.contains("-plans") { page = 1 }; if ProcessInfo.processInfo.arguments.contains("-monthly") { plan = StoreManager.monthly } }   // screenshots
        #endif
    }

    /// Screen 1: build trust in the trial before showing prices.
    private var reminder: some View {
        VStack(spacing: 18) {
            // Big text or a small phone: the page scrolls instead of cutting words off.
            ViewThatFits(in: .vertical) {
                promise(dragon: 170).frame(maxHeight: .infinity)
                promise(dragon: 100).frame(maxHeight: .infinity)
                promise(dragon: 60).frame(maxHeight: .infinity)
                ScrollView { promise(dragon: 60).padding(.horizontal, 22).padding(.bottom, 24) }.padding(.horizontal, -22)   // room for the card's shadow
            }
            Label("No payment due now", systemImage: "checkmark").font(AppFont.text(ts(15), .semibold)).foregroundStyle(Color(hex: 0x164A2C))
            Button("Continue for free") { withAnimation { page = 1 } }.buttonStyle(ChunkyButton())
        }
        .padding(22)
        .background(PaperWorld(place: .gold))
        .task(id: phase) { muted = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-notifsOff") { muted = true }   // screenshots
            #endif
        }
    }

    private func promise(dragon: CGFloat) -> some View {
        VStack(spacing: fit(18, 12)) {
            Text("We'll remind you\nbefore your trial ends").font(AppFont.title(ts(33), .heavy)).kerning(-1).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            dragonImage(game.state.stage).resizable().scaledToFit().frame(width: dragon, height: dragon).bob()
            VStack(alignment: .leading, spacing: 18) {
                timelineRow("lock.fill", .fire, "Today", "Seal the apps that eat your day. Full access.")
                timelineRow("bell.fill", .gold, "Day 2", muted ? "Notifications are off, so our reminder can't reach you." : "We send a reminder while you can still cancel for free.")
                if muted {
                    Button("Turn on notifications") { if let u = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(u) } }
                        .font(AppFont.text(ts(15), .bold)).foregroundStyle(Color.brand).frame(minHeight: 44).padding(.leading, 56).padding(.vertical, -12)
                }
                timelineRow("creditcard.fill", .mana, "After day 3", "Billing starts, unless you cancel at least 24 hours before.")
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .floatCard(pad: 0)
        }
    }

    private func timelineRow(_ icon: String, _ c: Color, _ t: String, _ s: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.system(size: ts(16), weight: .bold)).foregroundStyle(.white)
                .frame(width: 42, height: 42).background(Circle().fill(c).lit(Circle()).shadow(color: c.opacity(0.35), radius: 6, y: 4))
            VStack(alignment: .leading, spacing: 3) {
                Text(t).font(AppFont.text(ts(17), .bold))
                Text(s).font(AppFont.text(ts(14))).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    /// Screen 2: the plans.
    private var plans: some View {
        ZStack {
            PaperWorld(place: .blue)
            ScrollView {
                VStack(spacing: 14) {
                    dragonImage(game.state.stage).resizable().scaledToFit().frame(width: 130).bob().padding(.top, 30)
                    Text("Start your free trial").font(AppFont.title(ts(32), .heavy)).kerning(-1).multilineTextAlignment(.center)
                    Text("Your goal: \(ScrollGoal.text(forHours: guess)) less scrolling a day. That adds up to about \(ScrollGoal.daysPerYear(forHours: guess)) full days a year.").font(AppFont.text(ts(15), .medium)).foregroundStyle(Color.onSky).multilineTextAlignment(.center)
                    VStack(alignment: .leading, spacing: 10) {
                        perk("flame.fill", "All dragons (free stops at chapter \(GameRules.freeStageCap))")
                        perk("wand.and.stars", "Unlimited spells: work, weekend, bedtime, exams")
                        perk("chart.bar.fill", "Time won back: your days before and now")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).floatCard(pad: 16).padding(.bottom, 6)
                    planCard(StoreManager.yearly, "Yearly", "3 days free, then \(monthlyOf(StoreManager.yearly, "$3.33"))/mo", store.price(StoreManager.yearly, "$39.99"), unit: "per year", tag: "3 days free, save 58%")
                    planCard(StoreManager.monthly, "Monthly", "No free trial", store.price(StoreManager.monthly, "$7.99"), unit: "per month", tag: nil)
                    if plan == StoreManager.yearly { Label("No payment due now", systemImage: "checkmark").font(AppFont.text(ts(14), .semibold)).foregroundStyle(Color(hex: 0x164A2C)) }
                    else { Text("\(store.price(StoreManager.monthly, "$7.99")) is charged today, then every month.").font(AppFont.text(ts(14), .semibold)).foregroundStyle(Color.ink) }
                    if let m = store.message { Text(m).font(AppFont.text(13)).foregroundStyle(Color.fire2).multilineTextAlignment(.center) }
                    Button(plan == StoreManager.yearly ? "Start my free trial" : "Subscribe monthly") {
                        Task { if await store.buy(plan) { dismiss() } }
                    }
                    .buttonStyle(ChunkyButton()).disabled(store.busy)
                    HStack(spacing: 14) {
                        Button { Task { await store.restore(); if game.isPro { dismiss() } } } label: { Text("Restore").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                        Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) { Text("Terms").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                        Text("Cancel anytime in Settings")
                    }
                    .font(AppFont.text(ts(12))).foregroundStyle(Color.ink.opacity(0.8))
                    #if DEBUG
                    Button("🧪 Unlock Pro (test build only)") { store.setTestPro(true); dismiss() }.font(AppFont.text(13)).foregroundStyle(Color.mana)
                    #endif
                }
                .padding(20)
            }
            BookCloseButton(color: .muted) { showOffer() }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(.trailing, 16)
            if offer { offerView }
        }
        .onDisappear { timer?.invalidate() }
    }

    private func monthlyOf(_ id: String, _ fallback: String) -> String {
        guard let p = store.products[id] else { return fallback }
        return (p.price / 12).formatted(p.priceFormatStyle)
    }

    private func perk(_ i: String, _ t: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: i).font(.system(size: 17, weight: .bold)).foregroundStyle(Color.fire).frame(width: 28, height: 26)
            Text(t).font(AppFont.text(ts(14)))
        }
    }

    private func planCard(_ id: String, _ title: String, _ sub: String, _ price: String, unit: String, tag: String?) -> some View {
        Button { plan = id } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(AppFont.text(ts(17), .bold))
                    Text(sub).font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text(price).font(AppFont.text(ts(17), .bold))
                    Text(unit).font(AppFont.text(ts(12))).foregroundStyle(Color.muted)
                }
            }
            .padding(14)
            .floatCard(radius: 22, pad: 2)
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(plan == id ? Color.brand : .clear, lineWidth: 2.5))
            .overlay(alignment: .topLeading) {
                if let tag {
                    Text(tag).font(AppFont.text(ts(12.5), .bold)).foregroundStyle(Color.onFire)
                        .padding(.horizontal, 10).padding(.vertical, 3).background(Capsule().fill(Color.fire)).offset(x: 14, y: -9)
                }
            }
        }
        .buttonStyle(.press)
    }

    private func step(_ a: String, _ b: String) -> some View {
        VStack(spacing: 2) { Text(a).font(AppFont.text(ts(13), .bold)); Text(b).font(AppFont.text(ts(12))).foregroundStyle(Color.muted) }.frame(maxWidth: .infinity)
    }

    private var offerView: some View {
        ZStack {
            Color(hex: 0x1F1B2E, alpha: 0.55).ignoresSafeArea()
            VStack(spacing: 10) {
                Image(systemName: "gift.fill").font(.system(size: 46)).foregroundStyle(Color.goldLeaf).shadow(color: .cardShadow, radius: 6, y: 5)
                Text("Wait, wizard.").font(AppFont.title(ts(26), .bold))
                Text("The dragon doesn't want you to have this.\nOne-time offer, only right now:").multilineTextAlignment(.center).foregroundStyle(Color.muted)
                Text(store.price(StoreManager.yearly, "$39.99")).strikethrough().foregroundStyle(Color.muted) + Text("  40% off").foregroundStyle(Color.muted)
                Text("\(store.price(StoreManager.yearlyOffer, "$23.99")) / year").font(AppFont.title(ts(34), .bold)).foregroundStyle(Color.gold)
                Text(String(format: "Offer ends in %d:%02d", offerLeft / 60, offerLeft % 60)).font(AppFont.text(ts(13), .semibold).monospacedDigit()).foregroundStyle(Color.fire2)
                Button("Claim 40% off") { Task { if await store.buy(StoreManager.yearlyOffer) { dismiss() } } }
                    .buttonStyle(ChunkyButton.gold)
                    .padding(.top, 6)
                Button { dismiss() } label: { Text("No thanks, I'll keep scrolling").frame(minHeight: 44).contentShape(Rectangle()) }.font(AppFont.text(ts(14))).foregroundStyle(Color.muted)
            }
            .floatCard(radius: 30, pad: 24)
            .padding(22)
        }
        .transition(.scale.combined(with: .opacity))
    }

    private func showOffer() {
        // The offer shows once per launch of the paywall; closing it again just leaves.
        if offer { dismiss(); return }
        withAnimation(.spring) { offer = true }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            Task { @MainActor in offerLeft = max(0, offerLeft - 1); if offerLeft == 0 { t.invalidate() } }
        }
    }
}
