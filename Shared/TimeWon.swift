import SwiftUI

/// "Time won back": screen time before the first seal, compared with now.
/// Only the report extension may see real minutes, so it does the sums and draws the result. The app passes it two small facts.
struct TimeWon {
    struct Day: Equatable { var date: Date; var minutes: Int }
    enum Source { case measured, guess }

    var before: Int?             // minutes a day
    var source = Source.guess
    var after: [Day] = []        // full days since the first seal, oldest first

    static let startKey = "won.start", guessKey = "won.guess", measuredKey = "won.measured"

    init(days: [Day], start: Date, today: Date, guessHours: Double, remembered: Int = 0) {
        let used = days.filter { $0.minutes > 0 }.sorted { $0.date < $1.date }
        // The day of the first seal is half and half, and today is not over yet. Neither counts.
        after = used.filter { $0.date > start && $0.date < today }
        let old = used.filter { $0.date < start }.suffix(7)
        if old.count >= 3 { before = old.map(\.minutes).reduce(0, +) / old.count; source = .measured }
        else if remembered > 0 { before = remembered; source = .measured }
        else if guessHours > 0 { before = Int(guessHours * 60) }
    }

    var week: [Day] { Array(after.suffix(7)) }
    var now: Int? { week.isEmpty ? nil : week.map(\.minutes).reduce(0, +) / week.count }
    /// All days together, good and bad.
    var won: Int { before.map { b in after.reduce(0) { $0 + b - $1.minutes } } ?? 0 }
    /// Less a day right now. Below zero means more than before.
    var lessADay: Int { (before ?? 0) - (now ?? before ?? 0) }
    var fullDaysAYear: Int { max(0, lessADay) * 365 / 1440 }

    static func text(_ m: Int) -> String {
        let m = abs(m)
        return m < 60 ? "\(m)m" : m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)m"
    }
}

struct TimeWonView: View {
    var t: TimeWon
    private let ink = Color(red: 0.165, green: 0.129, blue: 0.251), muted = Color(red: 0.416, green: 0.373, blue: 0.471)
    private let good = Color(red: 0.2, green: 0.49, blue: 0.33), old = Color(red: 0.74, green: 0.7, blue: 0.79)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let before = t.before, let now = t.now {
                hero
                card {
                    row(t.source == .measured ? "Before your seal" : "Before (your guess)", before, old, max(before, now))
                    row(t.week.count == 1 ? "Now (1 day)" : "Now (last \(t.week.count) days)", now, now < before ? good : Color(red: 0.71, green: 0.21, blue: 0.12), max(before, now)).padding(.top, 12)
                }
                card {
                    HStack(spacing: 6) {
                        Text("Day by day").font(AppFont.text(15)).foregroundStyle(muted); Spacer()
                        Path { p in p.move(to: CGPoint(x: 0, y: 1)); p.addLine(to: CGPoint(x: 22, y: 1)) }.stroke(ink.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3])).frame(width: 22, height: 2)
                        Text("before").font(AppFont.text(13)).foregroundStyle(muted)
                    }
                    chart(before)
                }
                if t.fullDaysAYear > 0 {
                    Text("At this pace you win back about \(t.fullDaysAYear) full \(t.fullDaysAYear == 1 ? "day" : "days") a year.")
                        .font(AppFont.text(16, .semibold)).foregroundStyle(ink).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 6)
                }
            } else {
                card {
                    Text(t.before == nil ? "Nothing to compare yet" : "Your first day is still running").font(AppFont.title(22, .bold)).foregroundStyle(ink)
                    Text(t.before.map { "Before: \(TimeWon.text($0)) a day\(t.source == .guess ? ", your guess" : ""). Come back after your first full day to see what you won." }
                         ?? "Your iPhone has no screen time from before your seal.")
                        .font(AppFont.text(16)).foregroundStyle(muted).fixedSize(horizontal: false, vertical: true).padding(.top, 6)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.horizontal, 8).padding(.top, 4)
    }

    private var hero: some View {
        let n = t.after.count, span = n == 1 ? "1 day" : "\(n) days"
        return VStack(spacing: 2) {
            Text(t.won > 0 ? TimeWon.text(t.won) : "Not yet").font(AppFont.title(54, .bold)).foregroundStyle(t.won > 0 ? good : ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(t.won > 0 ? "won back in \(span)" : t.won == 0 ? "The same as before, over \(span)." : "\(TimeWon.text(t.won)) more than before, over \(span). Tomorrow is a clean page.")
                .font(AppFont.text(16, .medium)).foregroundStyle(ink.opacity(0.84)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    }

    private func row(_ name: String, _ m: Int, _ c: Color, _ top: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack { Text(name).font(AppFont.text(15)).foregroundStyle(muted); Spacer(); Text("\(TimeWon.text(m)) a day").font(AppFont.text(16, .bold)).foregroundStyle(ink) }
            GeometryReader { g in
                ZStack(alignment: .leading) { Capsule().fill(ink.opacity(0.07)); Capsule().fill(c).frame(width: max(12, g.size.width * CGFloat(m) / CGFloat(max(top, 1)))) }
            }
            .frame(height: 12)
        }
        .accessibilityElement(children: .combine)
    }

    /// The last 7 full days. The dashed line is "before".
    private func chart(_ before: Int) -> some View {
        let h: CGFloat = 96, top = CGFloat(max(before, t.week.map(\.minutes).max() ?? 0, 1))
        return HStack(alignment: .bottom, spacing: 8) {
            ForEach(t.week, id: \.date) { d in
                VStack(spacing: 5) {
                    UnevenRoundedRectangle(topLeadingRadius: 8, bottomLeadingRadius: 4, bottomTrailingRadius: 4, topTrailingRadius: 8, style: .continuous)
                        .fill(d.minutes < before ? good : old).frame(maxWidth: 38).frame(height: max(4, h * CGFloat(d.minutes) / top))
                    Text(d.date.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "en_US")))).font(AppFont.text(12)).foregroundStyle(muted).lineLimit(1).frame(height: 16)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore).accessibilityLabel("\(d.date.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "en_US")))): \(TimeWon.text(d.minutes))")
            }
        }
        .frame(height: h + 21, alignment: .bottom)
        .overlay(alignment: .bottom) {
            Path { p in p.move(to: .zero); p.addLine(to: CGPoint(x: 1000, y: 0)) }.stroke(ink.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                .frame(height: 1).clipped()
                .offset(y: -21 - h * CGFloat(before) / top)
        }
        .padding(.top, 12)
    }

    private func card<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 0) { c() }
            .frame(maxWidth: .infinity, alignment: .leading).padding(16)
            .background {
                let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
                shape.fill(.white).shadow(color: Color(red: 0.35, green: 0.23, blue: 0.11).opacity(0.14), radius: 5, y: 3)
            }
    }
}
