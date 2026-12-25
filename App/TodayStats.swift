import SwiftUI
import DeviceActivity

extension DeviceActivityReport.Context {
    static let topApps = Self("topApps")
}

/// Today's real screen time + top apps, drawn by the SpellReport extension.
struct TodayStats: View {
    @EnvironmentObject var game: GameModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Today on your phone").font(AppFont.text(ts(TypeScale.headline), .heavy))
                Spacer()
                Text("live").font(AppFont.text(ts(TypeScale.caption), .semibold)).foregroundStyle(Color.muted)
            }
            if game.authorized {
                DeviceActivityReport(.topApps, filter: filter)
                    .frame(height: 440).padding(.horizontal, -12)
            } else {
                Text("Turn on Screen Time access to see your real stats.")
                    .font(AppFont.text(ts(14))).foregroundStyle(Color.muted)
            }
        }
        .frosted()
    }

    private var filter: DeviceActivityFilter {
        let start = Calendar.current.startOfDay(for: .now)
        return DeviceActivityFilter(segment: .daily(during: DateInterval(start: start, end: .now)),
                                    users: .all, devices: .init([.iPhone]))
    }
}
