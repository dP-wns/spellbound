import DeviceActivity
import ManagedSettings
import SwiftUI

/// Shows real usage (app names, minutes, pickups) inside Spellbound.
/// Apple only allows this inside a report extension; the data never leaves the phone.
@main
struct SpellReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TopAppsReport { TopAppsView(config: $0) }
        TimeWonReport { TimeWonView(t: $0) }
    }
}

extension DeviceActivityReport.Context {
    static let topApps = Self("topApps")
    static let timeWon = Self("timeWon")
}

/// Adds up each day, then compares the days before the first seal with the days after it.
struct TimeWonReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .timeWon
    let content: (TimeWon) -> TimeWonView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> TimeWon {
        let cal = Calendar.current, today = cal.startOfDay(for: .now)
        var byDay: [Date: TimeInterval] = [:]
        for await d in data {
            for await seg in d.activitySegments { byDay[cal.startOfDay(for: seg.dateInterval.start), default: 0] += seg.totalActivityDuration }
        }
        let start = GameRules.date(AppGroup.defaults.string(forKey: TimeWon.startKey) ?? "") ?? today
        let t = TimeWon(days: byDay.map { .init(date: $0.key, minutes: Int($0.value / 60)) }, start: start, today: today,
                        guessHours: AppGroup.defaults.double(forKey: TimeWon.guessKey), remembered: UserDefaults.standard.integer(forKey: TimeWon.measuredKey))
        // iOS forgets old days after a while, so keep the measured "before" if this extension is allowed to.
        if t.source == .measured, let b = t.before { UserDefaults.standard.set(b, forKey: TimeWon.measuredKey) }
        return t
    }
}

struct AppUsage: Identifiable {
    let id: String
    let token: ApplicationToken?
    let category: String
    let seconds: TimeInterval
    let pickups: Int
}

struct TopAppsConfig {
    var total: TimeInterval = 0
    var pickups = 0
    var apps: [AppUsage] = []
}

struct TopAppsReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .topApps
    let content: (TopAppsConfig) -> TopAppsView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> TopAppsConfig {
        var cfg = TopAppsConfig()
        var byName: [String: AppUsage] = [:]
        for await d in data {
            for await seg in d.activitySegments {
                cfg.total += seg.totalActivityDuration
                for await cat in seg.categories {
                    for await app in cat.applications {
                        let name = app.application.localizedDisplayName ?? "App"
                        let old = byName[name]
                        byName[name] = AppUsage(id: name, token: app.application.token,
                                                category: cat.category.localizedDisplayName ?? "",
                                                seconds: (old?.seconds ?? 0) + app.totalActivityDuration,
                                                pickups: (old?.pickups ?? 0) + app.numberOfPickups)
                        cfg.pickups += app.numberOfPickups
                    }
                }
            }
        }
        cfg.apps = byName.values.sorted { $0.seconds > $1.seconds }.prefix(5).map { $0 }
        return cfg
    }
}

private let ink = Color(red: 0.165, green: 0.129, blue: 0.251)
private let muted = Color(red: 0.416, green: 0.373, blue: 0.471)
private let panel = ink.opacity(0.05)
private let fire2 = Color(red: 0.71, green: 0.21, blue: 0.12)

struct TopAppsView: View {
    var config: TopAppsConfig

    /// The app gives this a fixed height. With bigger or bold text it shows fewer apps instead of cutting the top off.
    var body: some View {
        ViewThatFits(in: .vertical) { page(5); page(4); page(3); page(2) }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func page(_ rows: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                stat("hourglass", fmt(config.total), "Screen time")
                stat("iphone.radiowaves.left.and.right", "\(config.pickups)", config.pickups == 1 ? "Pickup" : "Pickups")
            }
            Text("Top dragon food").font(AppFont.title(18, .bold)).foregroundStyle(ink).padding(.top, 18).padding(.bottom, 4)
            if config.apps.isEmpty {
                Text("No app use yet today. The dragon is starving.").font(AppFont.text(15)).foregroundStyle(muted)
            }
            ForEach(Array(config.apps.prefix(rows).enumerated()), id: \.element.id) { i, a in
                if i > 0 { Rectangle().fill(ink.opacity(0.1)).frame(height: 1).padding(.leading, 50) }
                HStack(spacing: 12) {
                    Group {
                        if let t = a.token { Label(t).labelStyle(.iconOnly).scaleEffect(1.5) } else { Image(systemName: "app.fill").foregroundStyle(muted) }
                    }
                    .frame(width: 38, height: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(a.id).font(AppFont.text(16, .semibold)).foregroundStyle(ink)
                        Text(a.category).font(AppFont.text(13)).foregroundStyle(muted)
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(fmt(a.seconds)).font(AppFont.text(16, .bold)).foregroundStyle(fire2).monospacedDigit()
                        Text("\(a.pickups) \(a.pickups == 1 ? "pickup" : "pickups")").font(AppFont.text(13)).foregroundStyle(muted)
                    }
                }
                .lineLimit(1).padding(.vertical, 9)
            }
        }
        .padding(.horizontal, 8)   // room for the soft shadows
    }

    private func stat(_ icon: String, _ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundStyle(fire2).frame(height: 20)
            Text(v).font(AppFont.title(26, .bold)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(l).font(AppFont.text(13)).foregroundStyle(muted).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background {
            let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
            shape.fill(.white).overlay(shape.strokeBorder(.white, lineWidth: 1)).shadow(color: Color(red: 0.35, green: 0.23, blue: 0.11).opacity(0.14), radius: 5, y: 3)
        }
        .padding(.top, 3)
    }

    private func fmt(_ t: TimeInterval) -> String {
        let m = Int(t / 60)
        return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m)m"
    }
}
