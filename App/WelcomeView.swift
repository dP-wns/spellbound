import SwiftUI
import FamilyControls

/// First launch, modeled on the best onboarding in the category:
/// 7 pages here + the 2 paywall pages = 9: hook → goal → name → Screen Time → apps → notifications → first hit.
struct WelcomeView: View {
    @EnvironmentObject var game: GameModel
    /// `true` when setup was finished, `false` when Screen Time access failed and the user moved on.
    var onDone: (Bool) -> Void
    @AppStorage("wizardName") private var name = ""
    /// Saved, because the last page sends people out of the app and iOS may close it meanwhile.
    @AppStorage("setupStep") private var step = 0
    @AppStorage("setupHitsBefore") private var hitsBefore = 0
    @AppStorage(ScrollGoal.hoursKey) private var hours = 4.0
    @State private var picking = false
    @State private var selection = FamilyActivitySelection()
    @State private var denied = false
    @State private var pageOpened = Date.distantPast
    private static let pages = 7
    private let total = pages + 2

    var body: some View {
        VStack(spacing: 0) {
            if step > 0 {
                HStack(spacing: 12) {
                    Button { withAnimation { step -= 1 } } label: { Image(systemName: "chevron.left").font(.system(size: ts(17), weight: .semibold)).foregroundStyle(Color.onSky).frame(width: 44, height: 44, alignment: .leading).contentShape(Rectangle()) }.buttonStyle(.press).accessibilityLabel("Back")
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.ink.opacity(0.08))
                            Capsule().fill(Color.ink).frame(width: g.size.width * Double(step) / Double(total - 1))
                        }
                    }
                    .frame(height: 6)
                }
                .padding(.horizontal, 20)
            }
            ScrollView {
                VStack(spacing: fit(18, 12)) { page }
                    .padding(.horizontal, 22).padding(.top, step == 0 ? 0 : fit(22, 6)).padding(.bottom, 20)
                    .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)

            VStack(spacing: 8) {
                Button(buttonTitle) { next() }
                    .buttonStyle(ChunkyButton())
                if let small = smallLine {
                    Text(small).font(AppFont.text(ts(13), .semibold)).foregroundStyle(Color.onSky).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                }
                #if DEBUG
                if step == 3 || step == 4 { Button("Skip (testing)") { step += 1 }.font(AppFont.text(13)).foregroundStyle(Color.muted) }
                #endif
            }
            .padding(.horizontal, 22).padding(.bottom, 14)
        }
        .foregroundStyle(Color.ink)
        .background(PaperWorld(place: place, hills: step == 0 ? 0.36 : 0.3).ignoresSafeArea(.all))
        .animation(.easeInOut(duration: 0.25), value: step)
        .onChange(of: step) { pageOpened = Date() }
        .familyActivityPicker(isPresented: $picking, selection: $selection)
        .onAppear { selection = game.foodList; step = min(max(step, 0), Self.pages - 1) }
        #if DEBUG
        .onAppear {
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-step"), i + 1 < a.count, let n = Int(a[i + 1]) { step = n }
        }
        #endif
    }

    /// Every setup page is its own place.
    private var place: Place { [.gold, .plum, .blue, .sand, .green, .peach.with(.village), .gold][min(max(step, 0), 6)] }

    // MARK: Pages
    @ViewBuilder private var page: some View {
        switch step {
        case 0:
            WelcomeCover()
        case 1:
            title("How long are you\non your phone?", "Turn the dial to your best guess.")
            HourDial(hours: $hours, size: fit(264, 196)).padding(.vertical, 6)
            VStack(spacing: 3) {
                Text("Your goal: \(ScrollGoal.text(forHours: hours)) less a day").font(AppFont.title(ts(20), .bold)).foregroundStyle(Color.ink)
                Text("That adds up to about \(ScrollGoal.daysPerYear(forHours: hours)) full days a year.").font(AppFont.text(ts(15))).foregroundStyle(Color.muted)
            }
            .multilineTextAlignment(.center).frame(maxWidth: .infinity).floatCard(radius: 24, pad: 16)
        case 2:
            title("Let's start\nwith you", "No real name needed.")
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(.white).frame(width: fit(188, 150), height: fit(188, 150)).shadow(color: .cardShadow, radius: 14, y: 8)
                    wizardImage().resizable().scaledToFit().frame(width: fit(150, 118)).bob()
                }
                .frame(maxWidth: .infinity)
                .overlay(alignment: .topTrailing) { SpeechBubble(text: name.isEmpty ? "Hey!" : "Hi, \(name)!").frame(maxWidth: 150, alignment: .trailing).offset(x: 14, y: -44) }
                Text("What should I call you?").font(AppFont.title(ts(21), .bold)).foregroundStyle(Color.ink)
                TextField("Wizard name", text: $name, prompt: Text("NightOwl").foregroundStyle(Color.muted))
                    .font(AppFont.text(ts(19), .semibold)).multilineTextAlignment(.center).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .padding(17).background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white).shadow(color: .cardShadow, radius: 8, y: 4))
            }
            .padding(.horizontal, 18).padding(.top, 30).padding(.bottom, 20).frame(maxWidth: .infinity)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 170, bottomLeadingRadius: 34, bottomTrailingRadius: 34, topTrailingRadius: 170, style: .continuous)
                    .fill(LinearGradient(colors: [.white.opacity(0.75), .white.opacity(0.5)], startPoint: .top, endPoint: .bottom))
            }
        case 3:
            title("Connect to\nScreen Time", "Spellbound uses Screen Time to seal the apps you pick. Your data stays private and never leaves your phone.")
            ScreenTimeAlertMock().environment(\.colorScheme, .dark)
            if denied {
                AppFont.rich("That didn't work. Try again and tap **Continue** on Apple's popup.", ts(15))
                    .foregroundStyle(Color.fire2)
                if let e = game.lastError { Text(e).font(AppFont.text(ts(13))).foregroundStyle(Color.muted) }
                Button("Not now") { finish(false) }
                    .font(AppFont.text(ts(16), .bold)).foregroundStyle(Color.ink).frame(maxWidth: .infinity, minHeight: 44)
            }
        case 4:
            if selectedCount == 0 {
                title("What feeds\nyour dragon?", "Pick 3–5 apps you open on autopilot.")
                VStack(spacing: 11) {
                    ForEach(Array(Self.feeders.enumerated()), id: \.offset) { _, f in
                        Button { picking = true } label: { PeekRow(title: f.0, note: f.1, critter: f.2) }.buttonStyle(PressCard())
                    }
                }
                AppFont.rich("These are groups in Apple's list. Tap the **arrow** next to one to see its apps.", ts(14))
                    .foregroundStyle(Color.onSky).multilineTextAlignment(.center).padding(.horizontal, 10)
            } else {
                title("Your dragon will\nguard \(BookText.count(selectedCount, selection.webDomainTokens.isEmpty ? "app" : "pick"))", "Nothing is sealed until you tap the button.")
                PopCard(colors: (Color(hex: 0xFFFDF9), Color(hex: 0xF3F9F2)), rise: 96) {
                    dragonImage(1).resizable().scaledToFit().frame(height: 170).bob()
                } content: { pickedApps }
            }
        case 5:
            title("Let the dragon\ntalk to you", "So you know when a break ends and how hard you hit at midnight.")
            VStack(spacing: 12) {
                notif("Your break is over", "Your apps are sealed again. The dragon is watching.")
                    .overlay(alignment: .topLeading) { Critter(.round, .awake, Critter.red, size: 96).frame(height: 64, alignment: .top).clipped().offset(x: 22, y: -63) }
                notif("Daily result", "You dealt 240 damage yesterday. Clean day!")
            }
            .padding(.top, 66)
        default:
            if firstHit {
                title("A good start", "You walked away and the dragon felt it.")
                StampLanding { DragonStamp(stage: 1, caption: "First hit", number: "-\(GameRules.walkAwayDamage)", width: 216) }.padding(.vertical, 10)
                VStack(spacing: 4) {
                    Text("That's the whole game").font(AppFont.title(ts(21), .bold)).foregroundStyle(Color.ink)
                    Text("Every dragon you beat becomes a stamp in your book.").font(AppFont.text(ts(16))).foregroundStyle(Color.muted)
                }
                .multilineTextAlignment(.center)
            } else {
                title("Now try to\nbreak your seal", "Go open one of the apps you sealed. \(gateHint)")
                ShieldMock()
            }
        }
    }

    /// iOS 26.5 opens the gate straight from the sealed app. Older versions need a tap on our notification.
    private var gateHint: String {
        if #available(iOS 26.5, *) { return "Tap **Face the dragon**, then walk away." }
        return "Tap **Face the dragon**, tap our notification, then walk away."
    }

    /// A hit since this page opened, from the gate or from "Close app".
    private var firstHit: Bool { game.state.closeHitsToday > hitsBefore }

    private var pickedApps: some View {
        VStack(spacing: 14) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 12)], spacing: 12) {
                ForEach(Array(selection.applicationTokens), id: \.self) { t in
                    Label(t).labelStyle(.iconOnly).scaleEffect(1.8).frame(width: 56, height: 56)
                }
                ForEach(Array(selection.categoryTokens), id: \.self) { t in
                    Label(t).labelStyle(.iconOnly).scaleEffect(1.8).frame(width: 56, height: 56)
                }
                ForEach(Array(selection.webDomainTokens), id: \.self) { t in
                    Label(t).labelStyle(.iconOnly).scaleEffect(1.8).frame(width: 56, height: 56)
                }
            }
            Button { picking = true } label: {
                Label("Edit apps", systemImage: "pencil").font(AppFont.text(ts(15), .bold)).foregroundStyle(Color.brand)
                    .padding(.horizontal, 14).frame(minHeight: 44).background(Capsule().fill(Color.brand.opacity(0.1)))
            }
            .buttonStyle(.press)
        }
        .frame(maxWidth: .infinity)
    }

    /// Real group names from Apple's list, so people know what to look for.
    private static let feeders: [(String, String, Critter)] = [
        ("Social", "Instagram, TikTok, X", Critter(.round, .greedy, Critter.red)),
        ("Entertainment", "YouTube, Netflix", Critter(.flame, .awake, Critter.gold)),
        ("Games", "The one more round kind", Critter(.wide, .wink, Critter.green)),
        ("Shopping & Food", "Carts at midnight", Critter(.tall, .sleepy, Critter.plum)),
    ]

    private var smallLine: String? {
        switch step {
        case 0: return "By continuing you agree to our Terms and Privacy Policy."
        case 4: return "You can change the list later."
        case 5: return "No spam."
        default: return nil
        }
    }

    private var selectedCount: Int { selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count }

    private var buttonTitle: String {
        switch step {
        case 0: return "Get started"
        case 1: return "That's my goal"
        case 3: return "Connect Screen Time"
        case 4: return selectedCount == 0 ? "Open the app list" : "Seal them"
        case 5: return "Turn on notifications"
        case Self.pages - 1: return firstHit ? "Continue" : "I'll try it later"
        default: return "Continue"
        }
    }

    private func next() {
        guard Date().timeIntervalSince(pageOpened) > 0.5 else { return }   // the second tap of a double tap belongs to the last page
        switch step {
        case 1:
            hours = hours   // saves the guess even if the dial was never turned
            step += 1
        case 3:
            Task {
                await game.requestAccess()
                if game.authorized { denied = false; step = 4 } else { denied = true }   // fixed page: a double tap must not skip one
            }
        case 4 where selectedCount == 0:
            picking = true
        case 4:
            game.setFoodList(selection)
            step += 1
        case 5:
            Task { await game.requestNotifications(); hitsBefore = game.state.closeHitsToday; step = 6 }
        case Self.pages - 1:
            finish(true)
        default:
            step += 1
        }
    }

    private func finish(_ sealed: Bool) {
        if name.isEmpty { name = "Wizard" }
        onDone(sealed)
    }

    // MARK: Pieces
    private func title(_ t: String, _ s: String) -> some View {
        VStack(spacing: 8) {
            Text(t).font(AppFont.title(ts(38), .heavy)).kerning(-1.2).lineSpacing(-4).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            if !s.isEmpty { AppFont.rich(s, ts(16)).foregroundStyle(Color.onSky) }
        }
        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity)
        .padding(.bottom, 4)
    }

    private func notif(_ t: String, _ s: String) -> some View {
        HStack(spacing: 12) {
            Image("appLogo").resizable().scaledToFit().frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                HStack { Text(t).font(AppFont.text(ts(15), .bold)); Spacer(); Text("now").font(AppFont.text(ts(12))).foregroundStyle(Color.muted) }
                Text(s).font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            }
        }
        .floatCard(radius: 22, pad: 14)
    }
}

// MARK: - Illustrations

/// Apple's permission popup, drawn, with the wizard pointing at "Continue".
struct ScreenTimeAlertMock: View {
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                Text("“Spellbound” Would Like to Access Screen Time").font(AppFont.text(ts(15), .bold)).multilineTextAlignment(.center)
                Text("Providing “Spellbound” access to Screen Time may allow it to see your activity data, restrict content, and limit the usage of apps and websites.")
                    .font(AppFont.text(ts(12))).multilineTextAlignment(.center).foregroundStyle(Color.white.opacity(0.75))
            }
            .padding(16)
            HStack(spacing: 10) {
                Text("Continue").font(AppFont.text(ts(15), .semibold)).frame(maxWidth: .infinity).padding(.vertical, 11)
                    .background(Capsule().fill(Color.white.opacity(0.15)))
                    .overlay(Capsule().stroke(Color.fire2, lineWidth: 3).padding(-4))
                Text("Don't Allow").font(AppFont.text(ts(15), .semibold)).frame(maxWidth: .infinity).padding(.vertical, 11)
                    .background(Capsule().fill(Color(hex: 0x0A84FF)))
            }
            .padding([.horizontal, .bottom], 14)
        }
        .foregroundStyle(.white)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: 0x2C2C2E)))
        .overlay(alignment: .bottomLeading) {
            HStack(spacing: 4) {
                wizardImage().resizable().scaledToFit().frame(width: 70)
                VStack(alignment: .leading, spacing: 2) {
                    Image(systemName: "arrow.up").font(.system(size: ts(22), weight: .heavy)).foregroundStyle(Color.fire2)
                    Text("Tap Continue,\nnot the blue one!").font(AppFont.text(ts(14), .heavy)).foregroundStyle(Color.fire)
                }
            }
            .offset(x: 14, y: 96)
        }
        .padding(.bottom, 100)
    }
}

/// The first page: every excuse we make, on paper, around the dragon that eats them.
struct WelcomeCover: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = false
    @State private var arrow = 0.0
    var body: some View {
        VStack(spacing: 0) {
            Text("Spellbound").font(AppFont.title(ts(20), .bold)).foregroundStyle(Color.ink).padding(.top, 14)
            Spacer(minLength: fit(60, 24))
            dragonImage(1).resizable().scaledToFit().frame(width: fit(206, 158)).bob()
                .shadow(color: Color(hex: 0x2A1608, alpha: 0.22), radius: 10, y: 9)
            Text("Stop scrolling.\nStarve the dragon.").font(AppFont.title(ts(39), .heavy)).kerning(-1.3).lineSpacing(-4).foregroundStyle(Color.ink)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.top, 14).accessibilityAddTraits(.isHeader)
            Text("Seal your apps. Walk away. Win.").font(AppFont.text(ts(17), .semibold)).foregroundStyle(Color.onSky).padding(.top, 8)
            CurlyArrow(progress: arrow).stroke(Color.ink.opacity(0.7), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                .frame(width: 84, height: fit(104, 84)).padding(.top, 10).accessibilityHidden(true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .containerRelativeFrame(.vertical) { h, _ in max(h - 24, fit(520, 470)) }
        .background { notes }
        .onAppear {
            guard !still else { shown = true; arrow = 1; return }
            shown = true
            withAnimation(.easeInOut(duration: 1.1).delay(0.8)) { arrow = 1 }
        }
    }
    private var notes: some View {
        ZStack {
            note("just one\nmore video", 0xFBE38E, .pin, -9, .topLeading, x: -14, y: 52, 0)
            note("wait, how is\nit 2 AM?", 0xD5DCFA, .tape, 8, .topTrailing, x: 14, y: 70, 1)
            note("5 more\nminutes...", 0xDCD0F4, .tape, 7, .bottomLeading, x: -14, y: fit(-26, 8), 2)
            note("what was I\ndoing again?", 0xF9CDB8, .pin, -7, .bottomTrailing, x: 14, y: fit(-44, 2), 3)
        }
        .accessibilityHidden(true)
    }
    private func note(_ t: String, _ c: UInt32, _ fix: StickyNote.Fix, _ tilt: Double, _ at: Alignment, x: CGFloat, y: CGFloat, _ i: Int) -> some View {
        StickyNote(text: t, paper: Color(hex: c), fix: fix, tilt: tilt, width: 116)
            .scaleEffect(shown ? 1 : 0.6).opacity(shown ? 1 : 0)
            .animation(still ? nil : .spring(response: 0.5, dampingFraction: 0.62).delay(0.12 + Double(i) * 0.12), value: shown)
            .offset(x: x, y: y).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: at)
    }
}

/// Apple's sealed-app screen, drawn, with the button to tap.
struct ShieldMock: View {
    var body: some View {
        VStack(spacing: 12) {
            dragonImage(1).resizable().scaledToFit().frame(width: fit(150, 110))
            Text("Instagram is sealed").font(AppFont.title(ts(21), .bold)).foregroundStyle(Color.ink)
            Text("Close app").font(AppFont.text(ts(15), .semibold)).foregroundStyle(Color.muted)
                .frame(maxWidth: .infinity).padding(.vertical, 12).background(Capsule().fill(Color.ink.opacity(0.08)))
            Text("Face the dragon").font(AppFont.text(ts(15), .bold)).foregroundStyle(Color.fire2)
                .frame(maxWidth: .infinity).padding(.vertical, 12)
                .overlay(Capsule().stroke(Color.fire2, lineWidth: 3))
        }
        .frame(maxWidth: .infinity).glass(radius: 24, pad: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Picture of a sealed app. Tap Face the dragon.")
    }
}
