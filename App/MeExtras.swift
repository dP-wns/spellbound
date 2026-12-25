import SwiftUI
import Charts

/// Wizard rank path, like 히네니's 씨앗 → 새싹 → 꽃봉오리 → 나무. Earned by kept days, never lost.
struct RankPath: View {
    @EnvironmentObject var game: GameModel
    var body: some View {
        let kept = game.state.keptDays, cur = game.rankIndex
        let ranks = GameRules.ranks
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(ranks[cur].name).font(AppFont.text(ts(22), .black))
                Text(ranks[cur].ko).font(AppFont.text(ts(13), .semibold)).foregroundStyle(Color.muted)
                Spacer()
                Text("\(kept) kept days").font(AppFont.text(ts(13), .semibold)).foregroundStyle(Color.muted)
            }
            HStack(spacing: 8) {
                ForEach(ranks.indices, id: \.self) { i in
                    let reached = i <= cur
                    VStack(spacing: 6) {
                        wizardImage().resizable().scaledToFit().frame(height: [34, 42, 50, 58][i])
                            .saturation(reached ? 1 : 0).opacity(reached ? 1 : 0.35)
                            .frame(height: 60, alignment: .bottom)
                        Text(ranks[i].name).font(AppFont.text(ts(11.5), .heavy)).foregroundStyle(reached ? Color.ink : Color.muted)
                        Text(ranks[i].days == 0 ? "start" : "\(ranks[i].days) days").font(AppFont.text(ts(10.5))).foregroundStyle(Color.muted)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(i == cur ? Color.brand.opacity(0.1) : Color.clear))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(i == cur ? Color.brand : .clear, lineWidth: 2))
                }
            }
            if cur + 1 < ranks.count {
                let a = ranks[cur].days, b = ranks[cur + 1].days
                GlossBar(value: Double(kept - a) / Double(b - a), colors: [Color.brandTop, .brand], height: 10)
                Text("\(ranks[cur + 1].name) in \(b - kept) kept day\(b - kept == 1 ? "" : "s") · ranks are never lost")
                    .font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            } else {
                Text("You reached the top. The dragons fear your name.").font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            }
        }
        .glass(radius: 22, pad: 16)
    }
}

/// This week's damage per day, with ‹ › to look back (like 히네니's 이번 주 기도).
struct WeekChart: View {
    var history: [String: DayLog]
    var todayDamage: Int
    @State private var offset = 0
    private let cal = Calendar.current

    var body: some View {
        let days = (0..<7).map { cal.date(byAdding: .day, value: $0 - 6 + offset * 7, to: cal.startOfDay(for: .now))! }
        let values = days.map { d in cal.isDateInToday(d) ? todayDamage : (history[GameRules.dayKey(d)]?.damage ?? 0) }
        let clean = days.filter { history[GameRules.dayKey($0)]?.status == 2 }.count
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button { withAnimation(.snappy) { offset -= 1 } } label: { Image(systemName: "chevron.left").frame(width: 30, height: 30) }
                Spacer()
                VStack(spacing: 2) {
                    Text(offset == 0 ? "This week" : offset == -1 ? "Last week" : "\(-offset) weeks ago").font(AppFont.text(ts(15), .heavy))
                    Text("\(days[0].formatted(.dateTime.month(.abbreviated).day())) – \(days[6].formatted(.dateTime.month(.abbreviated).day()))")
                        .font(AppFont.text(ts(12))).foregroundStyle(Color.muted)
                }
                Spacer()
                Button { withAnimation(.snappy) { offset += 1 } } label: { Image(systemName: "chevron.right").frame(width: 30, height: 30) }
                    .disabled(offset >= 0).opacity(offset >= 0 ? 0.25 : 1)
            }
            .font(AppFont.text(14, .bold)).foregroundStyle(Color.ink)
            HStack(spacing: 18) {
                stat("\(values.reduce(0, +))", "damage")
                stat("\(clean)", "clean days")
                stat("\(values.max() ?? 0)", "best day")
            }
            Chart {
                ForEach(Array(zip(days, values)), id: \.0) { d, v in
                    BarMark(x: .value("Day", d, unit: .day), y: .value("Damage", v), width: .ratio(0.55))
                        .foregroundStyle(cal.isDateInToday(d) ? Color.fire : (history[GameRules.dayKey(d)]?.status == 2 ? Color.brand : Color.brand.opacity(0.35)))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
            }
            .chartXAxis {
                AxisMarks(values: days) { v in
                    AxisValueLabel {
                        if let d = v.as(Date.self) {
                            Text(cal.isDateInToday(d) ? "Today" : d.formatted(.dateTime.weekday(.narrow)))
                                .font(AppFont.text(ts(11), cal.isDateInToday(d) ? .heavy : .semibold))
                        }
                    }
                }
            }
            .chartYAxis { AxisMarks(position: .leading) { _ in AxisGridLine().foregroundStyle(Color.line); AxisValueLabel() } }
            .frame(height: 150)
        }
        .glass(radius: 22, pad: 16)
    }

    private func stat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(v).font(AppFont.text(ts(24), .black))
            Text(l).font(AppFont.text(ts(12))).foregroundStyle(Color.muted)
        }
    }
}

/// Defeated dragons as twinkling cards: "beaten in 4 days" (like 히네니's 응답 간증).
struct VictoriesWall: View {
    var victories: [Victory]
    var body: some View {
        if victories.isEmpty {
            HStack(spacing: 12) {
                Text("✦").font(AppFont.text(ts(22))).foregroundStyle(Color.gold)
                Text("Your first defeated dragon will shine here.").font(AppFont.text(ts(14))).foregroundStyle(Color.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading).glass(radius: 20, pad: 16)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(victories.reversed()) { v in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 4) { FourStar().fill(Color(hex: 0xFFE08A)).frame(width: 11, height: 11); Text("in \(v.days) day\(v.days == 1 ? "" : "s")") }
                                .font(AppFont.text(ts(12), .heavy)).foregroundStyle(Color(hex: 0xFFE08A))
                            dragonImage(v.stage).resizable().scaledToFit().frame(height: 86).grayscale(0.2).frame(maxWidth: .infinity)
                            Text(v.name).font(AppFont.text(ts(16), .heavy)).foregroundStyle(.white).lineLimit(1)
                            Text("Stage \(v.stage) · \(v.date)").font(AppFont.text(ts(11.5))).foregroundStyle(.white.opacity(0.65))
                        }
                        .padding(14).frame(width: 170, alignment: .leading)
                        .background(ZStack {
                            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LinearGradient(colors: [Color(hex: 0x2B2466), Color(hex: 0x4A3D9E)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            StarField(count: 10).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        })
                        .shadow(color: Color(hex: 0x2B2466, alpha: 0.3), radius: 10, y: 6)
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 6)
            }
            .padding(.horizontal, -16)
        }
    }
}

/// Me > Text size, like 히네니's 글자 크기.
struct TextSizePicker: View {
    @AppStorage("textSize") private var level = 0
    var body: some View {
        HStack(spacing: 8) {
            ForEach(TextScale.names.indices, id: \.self) { i in
                Button { level = i } label: {
                    VStack(spacing: 2) {
                        Text("Aa").font(AppFont.text([15, 18, 21][i], .heavy))
                        Text(TextScale.names[i]).font(AppFont.text(ts(13), .semibold))
                    }
                    .foregroundStyle(level == i ? Color.brand : Color.ink)
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 14).fill(level == i ? Color.brand.opacity(0.1) : Color.bg))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(level == i ? Color.brand : .clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(level == i ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: level)
    }
}
