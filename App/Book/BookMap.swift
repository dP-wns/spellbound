import SwiftUI

/// World 1 as a map folded into the book: chapter 1 at the bottom, the boss at the top.
struct BookMapView: View {
    @EnvironmentObject var game: GameModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var selected: DragonInfo?
    @State private var unfolded = false

    private let xs: [CGFloat] = [0.5, 0.75, 0.28, 0.66, 0.27, 0.72, 0.34, 0.74, 0.3, 0.5]
    private var step: CGFloat { 104 + ts(38) }
    /// After chapter 10 the dragons come back for another round.
    private var lap: Int { (game.state.stage - 1) / 10 * 10 }
    private var here: Int { game.state.stage - lap }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Fire Volcano").font(.bookSerif(BookSize.lead)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                    Text("World 1, \(here - 1) of 10 defeated").font(.bookSans(BookSize.caption, .semibold)).foregroundStyle(Color.ink)
                }
                Spacer(minLength: 0)
                Button("Done") { dismiss() }.buttonStyle(BookLinkStyle(color: .ink))
            }
            .padding(.horizontal, BookPage.margin).padding(.top, 18).padding(.bottom, 10)
            .background { BookMapPaper.ground(10).shadow(color: Color(hex: 0x2A1608, alpha: 0.25), radius: 8, y: 2) }.zIndex(1)   // the road slides under the title
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach((1...10).reversed(), id: \.self) { n in row(n).frame(height: step).id(n) }
                    }
                    .padding(.vertical, 30)
                    .background { BookMapPaper(xs: xs, step: step, here: here) }
                    .rotation3DEffect(.degrees(unfolded || still ? 0 : 50), axis: (x: 1, y: 0, z: 0), anchor: .top, perspective: 0.4)
                }
                .scrollIndicators(.hidden)
                .onAppear {
                    UserDefaults.standard.set(true, forKey: "mapSeen")
                    DispatchQueue.main.async { proxy.scrollTo(here, anchor: .center) }
                    withAnimation(.easeOut(duration: 0.55)) { unfolded = true }
                }
            }
        }
        .fontDesign(nil)
        .background { VStack(spacing: 0) { BookMapPaper.ground(10); BookMapPaper.ground(1) }.ignoresSafeArea() }
        .sheet(item: $selected) { d in BookDragonPage(dragon: d, chapter: d.stage + lap).environmentObject(game) }
        .preferredColorScheme(.light)
    }

    private func row(_ n: Int) -> some View {
        let d = GameRules.dragons[n - 1], done = n < here, now = n == here, boss = d.tier == "boss"
        let size: CGFloat = boss ? 100 : 80
        return GeometryReader { g in
            Button { selected = d } label: {
                VStack(spacing: 4) {
                    ZStack {
                        Circle().fill(LinearGradient(colors: now ? [Color(hex: 0xFBEBC2), Color(hex: 0xEBC97F)] : [.white, Color(hex: 0xEFE4CE)], startPoint: .top, endPoint: .bottom))
                            .shadow(color: Color(hex: 0x5A3A1C, alpha: 0.28), radius: 10, y: 7)
                        if done || now { dragonImage(n).resizable().scaledToFit().padding(9) } else { BookSilhouette(stage: n).padding(9) }
                        Circle().strokeBorder(now ? Color.you : .white, lineWidth: now ? 4 : 2.5)
                    }
                    .frame(width: size, height: size)
                    .overlay(alignment: .topLeading) {
                        ZStack {
                            Circle().fill(done ? Color.goldLeaf : now ? Color.you : .white).lit(Circle(), 0.8).shadow(color: Color(hex: 0x5A3A1C, alpha: 0.3), radius: 4, y: 3)
                            if done { BookTick().stroke(Color.ink, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)).padding(8) }
                            else { Text("\(n + lap)").font(AppFont.title(13, .bold)).foregroundStyle(now ? BookInk.cream : Color.ink) }
                        }
                        .frame(width: 28, height: 28).offset(x: -6, y: -4)
                    }
                    .overlay(alignment: .bottomTrailing) { if now { wizardImage().resizable().scaledToFit().frame(height: 62).offset(x: 34, y: 6) } }
                    VStack(spacing: 1) {
                        Text(boss && !done && !now ? "World boss" : d.name).font(.bookSerif(BookSize.caption)).foregroundStyle(Color.ink)
                        Text(done ? "Defeated" : now ? "\(max(game.state.bossHP, 0).formatted()) of \(d.hp.formatted()) HP" : "\(d.hp.formatted()) HP").font(.bookSans(BookSize.caption)).foregroundStyle(Color.muted)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 5).glassSurface(Capsule(), tint: Color(hex: 0xFFFAEE, alpha: 0.7), taps: false)
                }
                .fixedSize().contentShape(Rectangle())
            }
            .buttonStyle(.press)
            .position(x: xs[n - 1] * g.size.width, y: g.size.height / 2)
            .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
            .accessibilityLabel("Chapter \(n + lap), \(boss && !done && !now ? "world boss" : d.name), \(done ? "defeated" : now ? "you are here" : "locked")")
        }
    }
}

/// A climb: green meadow at the bottom, sand in the middle, the volcano's glow at the top. Each strip of paper lies over the one above it.
private struct BookMapPaper: View {
    var xs: [CGFloat], step: CGFloat, here: Int
    /// The ground under a chapter.
    static func ground(_ n: Int) -> Color {
        Color(hex: [0xBFDDB0, 0xCDE2AE, 0xDFE6AC, 0xF0E4AA, 0xF6DC9C, 0xF7D08A, 0xF5C07A, 0xF2AE6E, 0xEE9C66, 0xEA8C60][min(max(n, 1), 10) - 1])
    }
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            func at(_ n: Int) -> CGPoint { CGPoint(x: xs[n - 1] * w, y: 30 + (CGFloat(10 - n) + 0.5) * step - 16) }
            func cut(_ p: Path, _ c: Color, _ shade: Double = 0.22, _ radius: CGFloat = 8) {
                var up = ctx; up.addFilter(.shadow(color: Color(hex: 0x2A1608, alpha: shade), radius: radius, y: 1))
                up.fill(p, with: .color(c))
            }
            func poly(_ pts: [(CGFloat, CGFloat)]) -> Path { Path { p in p.addLines(pts.map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath() } }

            ctx.fill(Path(CGRect(x: 0, y: -900, width: w, height: h + 1800)), with: .color(Self.ground(10)))
            // The volcano behind the boss
            let top = at(10), foot = top.y + step * 0.62
            cut(Path { p in
                p.move(to: CGPoint(x: -w * 0.1, y: foot)); p.addQuadCurve(to: CGPoint(x: w * 0.36, y: top.y - 78), control: CGPoint(x: w * 0.27, y: foot - 40))
                p.addLine(to: CGPoint(x: w * 0.64, y: top.y - 78)); p.addQuadCurve(to: CGPoint(x: w * 1.1, y: foot), control: CGPoint(x: w * 0.73, y: foot - 40)); p.closeSubpath()
            }, Color(hex: 0xC9603F))
            cut(Path(ellipseIn: CGRect(x: w * 0.36, y: top.y - 86, width: w * 0.28, height: 17)), Color(hex: 0xF6C04E), 0.15, 4)

            for n in (1...9).reversed() {
                let y = at(n).y - step * 0.34, side: CGFloat = n % 2 == 0 ? 1 : -1
                cut(Path { p in
                    p.move(to: CGPoint(x: -20, y: y + 16 * side)); p.addCurve(to: CGPoint(x: w + 20, y: y - 16 * side), control1: CGPoint(x: w * 0.32, y: y - 34 * side), control2: CGPoint(x: w * 0.68, y: y + 34 * side))
                    p.addLine(to: CGPoint(x: w + 20, y: h + 900)); p.addLine(to: CGPoint(x: -20, y: h + 900)); p.closeSubpath()
                }, Self.ground(n))
            }
            // What grows on the empty side of each stop: pines, then dunes, then glowing rocks
            for n in 1...9 {
                let p = at(n), x = n == 1 ? w * 0.14 : p.x > w / 2 ? w * 0.17 : w * 0.83
                for (dx, dy, s) in [(-12.0, 0.0, 1.0), (16, 10, 0.72)] as [(CGFloat, CGFloat, CGFloat)] {
                    let cx = x + dx, y = p.y + 22 + dy
                    if n <= 3 {
                        cut(Path(CGRect(x: cx - 2.5 * s, y: y - 6, width: 5 * s, height: 10)), Color(hex: 0x7A5636), 0.1, 2)
                        for i in 0..<3 { let b = y - 4 - CGFloat(i) * 13 * s, r = (17 - CGFloat(i) * 4) * s; cut(poly([(cx - r, b), (cx, b - 21 * s), (cx + r, b)]), [Color(hex: 0x5E8F62), Color(hex: 0x6E9F6C), Color(hex: 0x82B07A)][i], 0.2, 3) }
                    } else if n <= 6 {
                        cut(poly([(cx - 28 * s, y), (cx, y - 32 * s), (cx + 28 * s, y)]), Color(hex: 0xDDA452), 0.24, 5)
                        cut(poly([(cx, y - 32 * s), (cx + 28 * s, y), (cx + 6 * s, y)]), Color(hex: 0xC98C3E), 0, 0)
                    } else {
                        cut(poly([(cx - 22 * s, y), (cx - 14 * s, y - 26 * s), (cx + 2 * s, y - 38 * s), (cx + 16 * s, y - 20 * s), (cx + 23 * s, y)]), Color(hex: 0x8E3F33), 0.28, 5)
                        ctx.stroke(Path { q in q.addLines([(cx + 1 * s, y - 32 * s), (cx - 5 * s, y - 20 * s), (cx + 3 * s, y - 12 * s), (cx - 2 * s, y - 3)].map { CGPoint(x: $0.0, y: $0.1) }) }, with: .color(Color(hex: 0xF6C04E)), style: StrokeStyle(lineWidth: 2.5 * s, lineCap: .round, lineJoin: .round))
                    }
                }
            }
            // The road
            func road(_ a: Int, _ b: Int) -> Path {
                Path { p in
                    p.move(to: at(a))
                    if b > a { for n in a..<b { let s = at(n), e = at(n + 1), m = (s.y + e.y) / 2; p.addCurve(to: e, control1: CGPoint(x: s.x, y: m), control2: CGPoint(x: e.x, y: m)) } }
                }
            }
            var raised = ctx; raised.addFilter(.shadow(color: Color(hex: 0x5A3A1C, alpha: 0.22), radius: 7, y: 5))
            raised.stroke(road(1, 10), with: .color(Color(hex: 0xFFFCF4)), style: StrokeStyle(lineWidth: 20, lineCap: .round))
            ctx.stroke(road(here, 10), with: .color(.ink.opacity(0.6)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.1, 10]))
            ctx.stroke(road(1, here), with: .color(.you), style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [10, 9]))
        }
        .accessibilityHidden(true)
    }
}

/// One dragon's page.
struct BookDragonPage: View {
    @EnvironmentObject var game: GameModel
    var dragon: DragonInfo
    var chapter: Int
    var body: some View {
        let d = dragon, s = game.state
        let done = chapter < s.stage, now = chapter == s.stage, secret = !done && !now && d.tier == "boss"
        WorldPage(sky: Place.dragon(d.stage).sky, ground: 10, dock: false) {
            VStack(spacing: 0) {
                Text(secret ? "World boss" : d.name).font(.bookSerif(36, .heavy)).kerning(-0.9).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                Text("Chapter \(chapter)").font(.bookSans(BookSize.body, .semibold)).foregroundStyle(Color.onSky)
                Group {
                    if secret { BookSilhouette(stage: d.stage).frame(height: fit(210, 160)) }
                    else { BookDragon(stage: d.stage, width: BookDragon.fit(d.stage, width: 280, height: fit(210, 160)), breathes: now) }
                }
                .padding(.top, 14)
            }
            .frame(maxWidth: .infinity).padding(.top, 24)
        } scene: {
            PaperHills(place: .dragon(d.stage), rise: 150).frame(height: 120 + 150)
        } content: {
            Text("“\(d.taunt)”").font(.bookSerif(BookSize.lead)).foregroundStyle(Color.ink).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 11) {
                BookLeader(label: "Kind", value: BookBestiary.kind(d))
                BookLeader(label: "Strength", value: now ? "\(max(s.bossHP, 0).formatted()) of \(d.hp.formatted()) HP" : "\(d.hp.formatted()) HP", valueColor: .fire)
                BookLeader(label: "Reward", value: "\((d.hp / 6).formatted()) gold")
                if let v = s.victories.last(where: { $0.stage == chapter }) { BookLeader(label: "Defeated", value: "\(BookText.date(v.date, short: true)), in \(BookText.count(v.days, "day"))") }
            }
            .padding(.top, 18)
            if chapter > GameRules.freeStageCap && !game.isPro {
                Text("Chapters after \(GameRules.freeStageCap) need Spellbound Pro.").font(.bookSans(BookSize.body)).foregroundStyle(Color.muted).padding(.top, 16)
            }
        }
        .presentationDetents([.fraction(0.72), .large]).presentationDragIndicator(.visible)
        .preferredColorScheme(.light)
    }
}
