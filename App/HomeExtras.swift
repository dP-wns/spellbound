import SwiftUI

// Ideas brought over from the 히네니 app: a greeting that knows the time, a 7-day strip,
// a calm quote, a kind "welcome back", twinkling stars, and growth you never lose.

/// "Good evening, NightOwl." + date, like 히네니's 좋은 아침이에요.
struct GreetingHeader: View {
    @AppStorage("wizardName") private var name = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(AppFont.text(ts(14), .semibold)).foregroundStyle(Color.muted)
            Text(greeting).font(AppFont.text(ts(26), .black)).foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }
    private var greeting: String {
        let h = Calendar.current.component(.hour, from: .now)
        let when = h < 5 ? "Late night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : h < 22 ? "Good evening" : "Late night"
        let tail = h < 5 || h >= 22 ? "The dragon loves this hour. Don't feed it." : h < 12 ? "Let's starve the dragon today." : h < 17 ? "Keep your seal strong." : "Evenings are when dragons feast."
        return "\(when)\(name.isEmpty ? "" : ", \(name)").\n\(tail)"
    }
}

/// Last 7 days: ✦ clean day · ● kept with breaks · ○ broken · today ringed.
struct WeekStrip: View {
    var history: [String: DayLog]
    var todayStatus: Int?          // live status for today
    var body: some View {
        let cal = Calendar.current, today = cal.startOfDay(for: .now)
        HStack(spacing: 0) {
            ForEach((0..<7).reversed(), id: \.self) { back in
                let d = cal.date(byAdding: .day, value: -back, to: today)!
                let isToday = back == 0
                let st = isToday ? todayStatus : history[GameRules.dayKey(d)]?.status
                VStack(spacing: 5) {
                    ZStack {
                        Circle().fill(fill(st)).frame(width: 34, height: 34)
                        if st == 2 { FourStar().fill(.white).frame(width: 14, height: 14) }
                        else if st == 1 { Circle().fill(.white).frame(width: 9, height: 9) }
                        else if st == 0 { Image(systemName: "moon.zzz.fill").font(.system(size: 12)).foregroundStyle(Color.muted) }
                        else { Text("\(cal.component(.day, from: d))").font(AppFont.text(ts(12), .bold)).foregroundStyle(Color.muted) }
                    }
                    .overlay(Circle().stroke(isToday ? Color.brand : .clear, lineWidth: 2.5).padding(-3))
                    Text(isToday ? "Today" : d.formatted(.dateTime.weekday(.abbreviated)))
                        .font(AppFont.text(ts(11), isToday ? .heavy : .semibold))
                        .foregroundStyle(isToday ? Color.brand : Color.muted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement().accessibilityLabel("Your last 7 days")
    }
    private func fill(_ st: Int?) -> AnyShapeStyle {
        switch st {
        case 2: return AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xFFB067), .fire], startPoint: .top, endPoint: .bottom))
        case 1: return AnyShapeStyle(Color(hex: 0xFFC8A3))
        case 0: return AnyShapeStyle(Color.ink.opacity(0.06))
        default: return AnyShapeStyle(Color.ink.opacity(0.04))
        }
    }
}

/// Kind return after a gap: no guilt, just "good to see you".
struct WelcomeBackCard: View {
    @EnvironmentObject var game: GameModel
    @AppStorage("wizardName") private var name = ""
    var body: some View {
        if game.welcomeBackGap >= 2 {
            HStack(spacing: 14) {
                wizardImage().resizable().scaledToFit().frame(width: 54)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome back\(name.isEmpty ? "" : ", \(name)")!").font(AppFont.text(ts(17), .heavy))
                    Text("Your wizard missed you. Nothing is lost. One seal and the fight is back on.")
                        .font(AppFont.text(ts(14))).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Button { withAnimation { game.welcomeBackGap = 0 } } label: {
                    Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.muted).frame(width: 28, height: 28)
                }
                .accessibilityLabel("Close")
            }
            .frosted()
        }
    }
}

/// A calm quote with a thin line, like 히네니's verse of the week.
struct SpellOfTheWeek: View {
    var body: some View {
        let q = GameRules.weeklySpell()
        HStack(alignment: .top, spacing: 14) {
            RoundedRectangle(cornerRadius: 1).fill(Color.fire.opacity(0.5)).frame(width: 3)
            VStack(alignment: .leading, spacing: 8) {
                Text("SPELL OF THE WEEK").font(AppFont.text(ts(11.5), .heavy)).kerning(1.2).foregroundStyle(Color.fire2)
                Text(q.text).font(AppFont.title(ts(18), .medium)).italic().foregroundStyle(Color.ink)
                    .lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                Text("— \(q.by)").font(AppFont.text(ts(13))).foregroundStyle(Color.muted)
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Twinkling stars (ported from 히네니's StarField)

struct FourStar: Shape {
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY), w = r.width / 2, h = r.height / 2, k: CGFloat = 0.18
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - h))
        p.addQuadCurve(to: CGPoint(x: c.x + w, y: c.y), control: CGPoint(x: c.x + w * k, y: c.y - h * k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + h), control: CGPoint(x: c.x + w * k, y: c.y + h * k))
        p.addQuadCurve(to: CGPoint(x: c.x - w, y: c.y), control: CGPoint(x: c.x - w * k, y: c.y + h * k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - h), control: CGPoint(x: c.x - w * k, y: c.y - h * k))
        return p
    }
}

struct StarField: View {
    var count = 16
    var color = Color(hex: 0xFFE08A)
    @State private var seeds: [(CGFloat, CGFloat, CGFloat, Double, Bool)] = []
    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1 / 20)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                ZStack {
                    ForEach(seeds.indices, id: \.self) { i in
                        let s = seeds[i]
                        let o = (sin(t / (1.6 + s.3) + Double(i) * 1.7) + 1) / 2
                        Group {
                            if s.4 { FourStar().fill(color).frame(width: s.2, height: s.2) }
                            else { Circle().fill(color).frame(width: 2.5, height: 2.5) }
                        }
                        .opacity(0.15 + o * 0.75)
                        .scaleEffect(0.7 + o * 0.3)
                        .position(x: s.0 * geo.size.width, y: s.1 * geo.size.height)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            if seeds.isEmpty {
                seeds = (0..<count).map { _ in (.random(in: 0.04...0.96), .random(in: 0.05...0.95), .random(in: 7...14), .random(in: 0...2.5), Bool.random() || Bool.random()) }
            }
        }
    }
}

// MARK: - Text size (Me > Text size: Normal · Large · Extra large), like 히네니's 글자 크기

enum TextScale {
    static let names = ["Normal", "Large", "Extra large"]
    static var level: Int { UserDefaults.standard.integer(forKey: "textSize") }
    static var factor: CGFloat { [1.0, 1.12, 1.25][min(max(level, 0), 2)] }
}
/// Scaled font size. Every screen's text goes through this.
func ts(_ s: CGFloat) -> CGFloat { (s * TextScale.factor).rounded() }
