import SwiftUI
import DeviceActivity

// Parts of the home page that only appear when they are needed.

/// Is the seal really on? Read back from iOS. Blue button if it needs repair; quiet line if it works.
struct BookSealLine: View {
    @EnvironmentObject var game: GameModel
    var body: some View {
        switch game.sealStatus {
        case .noApps, .onBreak: EmptyView()   // the first-day list and the break note already say this
        case .working:
            HStack(spacing: 8) {
                BookTick().stroke(Color.good, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)).frame(width: 13, height: 11)
                Text("Seal is working").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.good)
            }
            .padding(.top, 12).accessibilityElement(children: .combine)
        case .broken:
            VStack(alignment: .leading, spacing: 12) {
                Text("Your apps are not sealed right now.").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.ink)
                Button("Fix my seal") { Task { await game.fixSeal() } }.buttonStyle(ChunkyButton())
            }
            .floatCard().padding(.top, 18)
        }
    }
}

/// While a break is running.
struct BookBreakNote: View {
    @EnvironmentObject var game: GameModel
    var body: some View {
        if let end = game.breakEnds {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                let left = max(0, Int(end.timeIntervalSince(ctx.date)))
                VStack(spacing: 0) {
                    HStack(spacing: 14) {
                        BookSeal(phase: .open, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("On a break").font(.bookSerif(BookSize.lead)).foregroundStyle(Color.ink)
                            Text(String(format: "Apps seal again in %d:%02d", left / 60, left % 60)).font(.bookSans(BookSize.body)).monospacedDigit().foregroundStyle(Color.muted)
                        }
                        Spacer(minLength: 0)
                        Button("End now") { game.endBreakNow() }.buttonStyle(.bookLink)
                    }
                }
                .floatCard(pad: 16)
                .onChange(of: end <= ctx.date) { _, over in if over { game.reload() } }
            }
            .padding(.top, 16)
        }
    }
}

/// Free players stop at the last free dragon.
struct BookProNote: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Chapter \(game.state.stage + 1) is locked").font(.bookSerif(BookSize.lead)).foregroundStyle(Color.ink)
            Text("\(game.state.dragon.name) is down to its last HP. Go Pro to land the final blow.")
                .font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
            Button("See Spellbound Pro") { router.route = .paywall }.buttonStyle(ChunkyButton())
        }
        .frame(maxWidth: .infinity, alignment: .leading).floatCard().padding(.top, 16)
    }
}

/// Kind return after a gap.
struct BookWelcomeNote: View {
    @EnvironmentObject var game: GameModel
    @AppStorage("wizardName") private var name = ""
    var body: some View {
        if game.welcomeBackGap >= 2 {
            BookSection(title: "Welcome back\(name.isEmpty ? "" : ", \(name)")") {
                BookCloseButton(color: .muted, label: "Close this note") { withAnimation { game.welcomeBackGap = 0 } }.frame(height: 24)
            } content: {
                Text("Your wizard missed you. Nothing is lost. One seal and the fight is back on.")
                    .font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Four small things to try on the first day.
struct BookFirstDay: View {
    @EnvironmentObject var game: GameModel
    var openMap: () -> Void
    @AppStorage("triedGate") private var triedGate = false
    @AppStorage("widgetTipSeen") private var widgetTip = false
    @AppStorage("checklistHidden") private var hidden = false
    @AppStorage("mapSeen") private var mapSeen = false
    @State private var open = true
    @State private var help: Help?

    private enum Help: String, Identifiable { case gate, widget; var id: String { rawValue } }

    var body: some View {
        let sealOn = game.sealStatus == .working || game.sealStatus == .onBreak   // really on, not just picked
        let done = [sealOn, triedGate, widgetTip, mapSeen].filter { $0 }.count
        if !hidden && done < 4 {
            BookSection(title: "Your first day") {
                Button { withAnimation { open.toggle() } } label: { Text(open ? "\(done) of 4 done, fold" : "\(done) of 4 done, open") }
                    .buttonStyle(.bookLink).frame(height: 24)
                    .accessibilityLabel("\(done) of 4 done. \(open ? "Fold" : "Open") the list")
            } content: {
                if open {
                    VStack(spacing: 0) {
                        row("Cast your all-day seal", sealOn); BookLine()
                        row("Try opening a sealed app", triedGate) { help = .gate }; BookLine()
                        row("Add the dragon widget", widgetTip) { help = .widget }; BookLine()
                        row("Peek at the world map", mapSeen, action: "Open", openMap)
                    }
                    Button("Hide this list") { withAnimation { hidden = true } }.buttonStyle(BookLinkStyle(color: .muted)).padding(.top, -12)
                }
            }
            .sheet(item: $help) { h in sheet(h).presentationDetents([.medium, .large]) }
        }
    }

    private func row(_ title: String, _ ok: Bool, action: String = "Show me", _ tap: (() -> Void)? = nil) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(ok ? AnyShapeStyle(Color.good) : AnyShapeStyle(Color.ink.opacity(0.08).shadow(.inner(color: .black.opacity(0.25), radius: 2, y: 1))))
                if ok { BookTick().stroke(.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)).padding(7) }
            }
            .frame(width: 26, height: 26)
            Text(title).font(.bookSans(BookSize.body)).foregroundStyle(ok ? Color.muted : Color.ink).strikethrough(ok).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if !ok, let tap { Button(action, action: tap).buttonStyle(BookLinkStyle(side: .trailing)) }
        }
        .frame(minHeight: 50)
        .accessibilityElement(children: .combine).accessibilityValue(ok ? "Done" : "To do")
    }

    @ViewBuilder private func sheet(_ h: Help) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(h == .gate ? "Try opening a sealed app" : "Add the dragon widget").font(.bookSerif(BookSize.lead)).foregroundStyle(Color.ink)
                if h == .gate {
                    step(1, "Go to your Home Screen")
                    step(2, "Open one of your dragon-food apps (like Instagram)")
                    if #available(iOS 26.5, *) { step(3, "Tap **Face the dragon**") }
                    else { step(3, "Tap **Face the dragon**, then the notification") }
                    step(4, "Beat the challenge, or walk away for a free hit")
                } else {
                    step(1, "Press and hold an empty spot on your Home Screen")
                    step(2, "Tap **Edit**, then **Add Widget**")
                    step(3, "Search **Spellbound** and pick a size")
                }
                Button(h == .gate ? "Got it" : "Done") { if h == .gate { triedGate = true } else { widgetTip = true }; help = nil }
                    .buttonStyle(ChunkyButton()).padding(.top, 8)
            }
            .padding(BookPage.margin).padding(.top, 12)
        }
        .fontDesign(nil).background(Air()).preferredColorScheme(.light)
    }
    private func step(_ n: Int, _ t: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text("\(n)").font(.bookSerif(BookSize.lead)).foregroundStyle(Color.ink).frame(width: 18, alignment: .leading)
            AppFont.rich(t, ts(BookSize.body)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct BookTick: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.width * 0.38, y: r.maxY - 1)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY + 1)) }
    }
}

/// Today's real screen time and top apps, drawn by the SpellReport extension.
struct BookUsage: View {
    @EnvironmentObject var game: GameModel
    @Binding var tab: Tab
    var body: some View {
        BookSection("Today on your phone", note: game.authorized ? "live" : "") {
            if game.authorized {
                DeviceActivityReport(.topApps, filter: filter).frame(height: 480).padding(.horizontal, -8)
            } else {
                Text("Turn on Screen Time access to see your real stats.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                Button("Go to settings in Me") { tab = .me }.buttonStyle(.bookLink).padding(.top, -12)
            }
        }
    }
    private var filter: DeviceActivityFilter {
        DeviceActivityFilter(segment: .daily(during: DateInterval(start: Calendar.current.startOfDay(for: .now), end: .now)), users: .all, devices: .init([.iPhone]))
    }
}
