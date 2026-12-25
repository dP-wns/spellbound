import DeviceActivity
import SwiftUI

extension DeviceActivityReport.Context { static let timeWon = Self("timeWon") }

/// In Me: what using Spellbound gives back. Free users see their goal, Pro users their real days.
struct BookTimeWonCard: View {
    @EnvironmentObject var game: GameModel
    @EnvironmentObject var router: Router
    @AppStorage(ScrollGoal.hoursKey) private var guess = 0.0
    @State private var open = false
    var body: some View {
        BookSection("Time won back", note: game.isPro ? "" : "Pro") {
            Text("Your goal: \(ScrollGoal.text(forHours: guess)) less a day. Keep it up and that adds up to about \(ScrollGoal.daysPerYear(forHours: guess)) full days a year.")
                .font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
            Button(game.isPro ? "See what you won" : "See your real days with Pro") { if game.isPro { open = true } else { router.route = .paywall } }.buttonStyle(DarkButton())
        }
        .sheet(isPresented: $open) { BookTimeWonPage().environmentObject(game).environment(\.onSheet, false) }
        #if DEBUG
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-won") { open = true } }   // screenshots
        #endif
    }
}

struct BookTimeWonPage: View {
    @EnvironmentObject var game: GameModel
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack { Spacer(); BookCloseButton(color: .muted) { dismiss() } }
                Text("Time won back").font(AppFont.title(ts(35), .bold)).kerning(-0.8).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                if game.authorized || demo != nil {
                    report.frame(height: 560)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Turn on Screen Time access to see your real days.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                        Button("Turn it on") { Task { await game.requestAccess() } }.buttonStyle(ChunkyButton())
                    }
                    .floatCard()
                }
                Text("Before is your average in the week before your first seal. If your iPhone has no record of it, we use your guess from setup. It can take a few seconds to load, and it all stays on this iPhone.")
                    .font(.bookSans(BookSize.caption)).foregroundStyle(Color.onSky).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 10)
            }
            .padding(BookPage.margin)
        }
        .scrollIndicators(.hidden).background(PaperWorld(place: .green.with(.pines), hills: 0.16)).preferredColorScheme(.light)
    }

    @ViewBuilder private var report: some View {
        if let demo { TimeWonView(t: demo) } else { DeviceActivityReport(.timeWon, filter: filter) }
    }
    /// From a week before the first seal until now, one block per day.
    private var filter: DeviceActivityFilter {
        let cal = Calendar.current, today = cal.startOfDay(for: .now)
        let start = GameRules.date(AppGroup.defaults.string(forKey: TimeWon.startKey) ?? "") ?? today
        return DeviceActivityFilter(segment: .daily(during: DateInterval(start: cal.date(byAdding: .day, value: -7, to: min(start, today))!, end: .now)), users: .all, devices: .init([.iPhone]))
    }

    /// The simulator has no Screen Time, so screenshots use made-up days: -wonDemo good|bad|new
    private var demo: TimeWon? {
        #if DEBUG
        guard let kind = UserDefaults.standard.string(forKey: "wonDemo") else { return nil }
        let cal = Calendar.current, today = cal.startOfDay(for: .now)
        let list = kind == "new" ? [] : kind == "bad" ? [330, 300, 345] : [250, 190, 310, 175, 205, 160, 228, 150, 181]
        let days = list.enumerated().map { i, m in TimeWon.Day(date: cal.date(byAdding: .day, value: i - list.count, to: today)!, minutes: m) }
        return TimeWon(days: days, start: cal.date(byAdding: .day, value: -list.count - 1, to: today)!, today: today, guessHours: 5, remembered: kind == "good" ? 288 : 0)
        #else
        return nil
        #endif
    }
}
