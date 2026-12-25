import WidgetKit
import SwiftUI

/// Home-screen widget: your current dragon, its HP, your streak and today's spells.
struct DragonEntry: TimelineEntry {
    let date: Date
    let state: GameState
    let kept: Int
    let total: Int
}

struct DragonProvider: TimelineProvider {
    func placeholder(in context: Context) -> DragonEntry { DragonEntry(date: .now, state: GameState(), kept: 2, total: 3) }
    func getSnapshot(in context: Context, completion: @escaping (DragonEntry) -> Void) { completion(make()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DragonEntry>) -> Void) {
        completion(Timeline(entries: [make()], policy: .after(.now.addingTimeInterval(30 * 60))))
    }
    private func make() -> DragonEntry {
        let s = Store.state()
        let spells = Store.spells().filter { !$0.isEmpty }
        let kept = spells.filter { s.today[$0.id]?.broken != true }.count
        return DragonEntry(date: .now, state: s, kept: kept, total: spells.count)
    }
}

private let fire2 = Color(red: 0.94, green: 0.39, blue: 0.11)
private let hp = Color(red: 0.9, green: 0.28, blue: 0.3)
private let muted = Color(red: 0.42, green: 0.39, blue: 0.5)

struct DragonWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var e: DragonEntry

    var body: some View {
        let s = e.state, d = s.dragon
        let frac = max(0, Double(s.bossHP)) / Double(d.hp)
        Group {
            if family == .accessoryCircular {
                // Lock screen: dragon HP ring
                Gauge(value: frac) {
                    Image(systemName: "flame.fill")
                } currentValueLabel: {
                    Text("\(Int(frac * 100))").font(AppFont.text(15, .heavy))
                }
                .gaugeStyle(.accessoryCircularCapacity)
            } else if family == .accessoryRectangular {
                // Lock screen: stage, HP, streak
                VStack(alignment: .leading, spacing: 2) {
                    Text("Chapter \(s.stage), \(d.name)").font(AppFont.text(13, .heavy)).lineLimit(1)
                    Gauge(value: frac) { EmptyView() }.gaugeStyle(.accessoryLinearCapacity)
                    Text("\(Int(frac * 100))% HP, streak \(s.streak), \(e.kept)/\(e.total) sealed").font(AppFont.text(12, .semibold)).lineLimit(1)
                }
            } else if family == .systemSmall {
                VStack(spacing: 4) {
                    HStack {
                        Text("Chapter \(s.stage)").font(AppFont.text(11, .bold)).foregroundStyle(fire2)
                        Spacer()
                        Text("🔥\(s.streak)").font(AppFont.text(11, .bold))
                    }
                    Image("dragon\((s.stage - 1) % 10 + 1)").resizable().scaledToFit().frame(maxHeight: 74)
                    bar(frac)
                    Text("\(max(s.bossHP, 0)) HP left").font(AppFont.text(10, .semibold)).foregroundStyle(muted)
                }
            } else {
                HStack(spacing: 12) {
                    Image("dragon\((s.stage - 1) % 10 + 1)").resizable().scaledToFit().frame(width: 110)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Chapter \(s.stage), \(d.name)").font(AppFont.text(14, .bold)).lineLimit(1)
                        bar(frac)
                        Text("\(max(s.bossHP, 0)) / \(d.hp) HP").font(AppFont.text(11)).foregroundStyle(muted)
                        HStack(spacing: 10) {
                            Label("\(e.kept)/\(e.total) holding", systemImage: "shield.fill").foregroundStyle(e.kept == e.total ? .green : fire2)
                            Text("🔥 \(s.streak)")
                        }
                        .font(AppFont.text(11, .semibold))
                        Text(e.kept == e.total && e.total > 0 && s.breaksToday == 0 ? "Clean day: x1.5 damage tonight" : "\"\(d.taunt)\"")
                            .font(AppFont.text(10)).foregroundStyle(muted).lineLimit(2)
                    }
                }
            }
        }
        .foregroundStyle(family == .accessoryCircular || family == .accessoryRectangular ? Color.primary : Color(red: 0.12, green: 0.105, blue: 0.18))
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 1, green: 0.85, blue: 0.72), Color(red: 0.95, green: 0.93, blue: 0.98)], startPoint: .top, endPoint: .bottom)
        }
    }

    private func bar(_ f: Double) -> some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.08))
                Capsule().fill(LinearGradient(colors: [Color(red: 0.76, green: 0.15, blue: 0.17), hp], startPoint: .leading, endPoint: .trailing))
                    .frame(width: g.size.width * f)
            }
        }
        .frame(height: 8)
    }
}

struct DragonWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DragonWidget", provider: DragonProvider()) { DragonWidgetView(e: $0) }
            .configurationDisplayName("Your dragon")
            .description("See the fight without opening the app.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

@main
struct SpellWidgetBundle: WidgetBundle {
    var body: some Widget { DragonWidget() }
}
