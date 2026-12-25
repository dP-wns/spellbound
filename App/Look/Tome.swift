import SwiftUI
import FamilyControls
import ManagedSettings

// Every spell is a real spellbook. The covers are pictures drawn by design/spellbooks/make_books.py.
// One thing sits in the middle: a gem, or the app when the spell seals just one. Groups go in a tidy row below.

/// Which of the eight covers a spell wears.
enum TomeArt {
    static let seal = "seal"
    static let shelf = ["social", "games", "shop", "webtoon", "short", "night", "exam"]
    static func bundle(_ id: String) -> String { shelf.contains(id) ? id : seal }
    /// A ready-made spell keeps its cover. Your own spells get one from their id, so it never changes.
    static func spell(_ s: Spell) -> String {
        s.isMain ? seal : SpellBundle.matching(s).map { bundle($0.id) } ?? shelf[Int(s.id.uuid.0) % shelf.count]
    }
    // Where things are in the picture (same numbers as make_books.py)
    static let size = CGSize(width: 1114, height: 1508)
    static let ratio = size.height / size.width
    static let gem = CGPoint(x: 580 / size.width, y: 684 / size.height), gemRadius = 183 / size.width
    static let hinge = UnitPoint(x: 24 / size.width, y: 0.45)
}

/// The apps in a spell, whatever they are: apps first, then whole categories.
struct SealedApps {
    var selection: FamilyActivitySelection
    var count: Int {
        let n = selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
        #if targetEnvironment(simulator)
        let pretend = UserDefaults.standard.integer(forKey: "apps"); if n > 0 && pretend > 0 { return pretend }   // screenshots: -apps 6
        #endif
        return n
    }
    /// One icon, drawn by iOS from its private token. iOS draws them at 20 points.
    @ViewBuilder func icon(_ i: Int, _ size: CGFloat) -> some View {
        Group {
            #if targetEnvironment(simulator)
            BrandIcon(brand: [.instagram, .youtube, .tiktok, .x, .threads, .facebook, .netflix][i % 7], size: size)   // the simulator has no real icons
            #else
            let apps = Array(selection.applicationTokens), cats = Array(selection.categoryTokens), webs = Array(selection.webDomainTokens)
            if i < apps.count { Label(apps[i]).labelStyle(.iconOnly).scaleEffect(size / 20) }
            else if i < apps.count + cats.count { Label(cats[i - apps.count]).labelStyle(.iconOnly).scaleEffect(size / 20) }
            else if i < apps.count + cats.count + webs.count { Label(webs[i - apps.count - cats.count]).labelStyle(.iconOnly).scaleEffect(size / 20) }
            #endif
        }
        .frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
    }
}

/// Small icons, all the same size, in one straight line: up to four, then "+3".
struct AppRow<Icon: View>: View {
    var count: Int
    var size: CGFloat = 26
    @ViewBuilder var icon: (Int, CGFloat) -> Icon
    var body: some View {
        let shown = count > 5 ? 4 : count
        HStack(spacing: 5) {
            ForEach(0..<shown, id: \.self) { icon($0, size).overlay(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous).strokeBorder(Color.ink.opacity(0.14), lineWidth: 0.7)) }
            if count > shown {
                Text("+\(count - shown)").font(AppFont.text(12, .bold)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(width: size, height: size).background(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous).fill(Color.ink.opacity(0.09)))
            }
        }
        .accessibilityHidden(true)
    }
}

/// The book itself. `apps` is only used when there is exactly one: it takes the gem's place.
struct TomePicture: View {
    var art: String
    var width: CGFloat
    var apps: SealedApps?
    var body: some View {
        Image("tome-\(art)").resizable().interpolation(.high).frame(width: width, height: width * TomeArt.ratio)
            .overlay { if let apps, apps.count == 1 { GemIcon(width: width) { apps.icon(0, $0) } } }
            .shadow(color: Color(hex: 0x2A1608, alpha: 0.3), radius: width * 0.06, x: width * 0.02, y: width * 0.05)
            .accessibilityHidden(true)
    }
}
/// Something set into the gem's metal ring.
struct GemIcon<C: View>: View {
    var width: CGFloat
    @ViewBuilder var content: (CGFloat) -> C
    var body: some View {
        let d = width * TomeArt.gemRadius * 2
        ZStack {
            Circle().fill(RadialGradient(colors: [Color(hex: 0x3A2E5C), Color(hex: 0x120D22)], center: .center, startRadius: 0, endRadius: d * 0.55)
                .shadow(.inner(color: .black.opacity(0.8), radius: d * 0.07, y: d * 0.05)))
            content(d * 0.62)
        }
        .frame(width: d, height: d).position(x: width * TomeArt.gem.x, y: width * TomeArt.ratio * TomeArt.gem.y)
    }
}

// MARK: - On the shelf

/// One spellbook: the cover, then its name, rule and apps below, so nothing is printed over the carving.
struct TomeCard<Row: View>: View {
    var art: String
    var title: String
    var rule: String
    var note: String
    var apps: SealedApps?
    /// Not holding: the book has lost its color.
    var faded = false
    var wide = false
    var selected = false
    @ViewBuilder var row: Row

    var body: some View {
        Group {
            if wide {
                HStack(spacing: 20) { TomePicture(art: art, width: 136, apps: apps); words(.leading); Spacer(minLength: 0) }
            } else {
                VStack(spacing: 8) {
                    TomePicture(art: art, width: 148, apps: apps).saturation(faded ? 0.25 : 1).opacity(faded ? 0.8 : 1)
                    words(.center)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(selected ? 8 : 0)
        .background { if selected { RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.brand.opacity(0.1)).overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.brand, lineWidth: 2.5)) } }
        .contentShape(Rectangle())
    }
    private func words(_ side: HorizontalAlignment) -> some View {
        VStack(alignment: side, spacing: 2) {
            Text(title).font(.bookSerif(wide ? 26 : 19)).foregroundStyle(Color.ink).lineLimit(wide ? 1 : 2).minimumScaleFactor(0.75)
            Text(rule).font(.bookSans(wide ? 16 : 15, .bold)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.75)
            Text(note).font(.bookSans(BookSize.caption, .semibold)).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.8)
            row.padding(.top, 7)
        }
        .multilineTextAlignment(side == .center ? .center : .leading)
    }
}

/// An unwritten book: only its outline.
struct BlankTome: View {
    var text: String
    var body: some View {
        let w: CGFloat = 148, shape = UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 6, bottomTrailingRadius: 10, topTrailingRadius: 10, style: .continuous)
        VStack(spacing: 8) {
            shape.fill(Color.brand.opacity(0.05)).overlay(shape.strokeBorder(Color.brand.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [7, 6])))
                .overlay(alignment: .leading) { Rectangle().fill(Color.brand.opacity(0.25)).frame(width: 1.5).padding(.leading, 20) }
                .overlay { Image(systemName: "plus").font(.system(size: 30, weight: .bold)).foregroundStyle(Color.brand).padding(.leading, 20) }
                .frame(width: w * 0.94, height: w * 1.25).frame(width: w, height: w * TomeArt.ratio)
            Text(text).font(.bookSerif(17)).foregroundStyle(Color.brand).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity).contentShape(Rectangle())
    }
}

/// A small spellbook for rows.
struct MiniTome: View {
    var spell: Spell
    var body: some View { TomePicture(art: TomeArt.spell(spell), width: 50, apps: SealedApps(selection: spell.selection)) }
}

// MARK: - The grand spellbook

/// The all-day seal. Holding: strapped shut with lightning around it. Open: the cover swings, a spell page shows, the storm is gone.
struct GrandTome: View {
    var phase: BookSeal.Phase
    var selection: FamilyActivitySelection
    var width: CGFloat = 150
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let h = width * TomeArt.ratio, on = phase == .holding, apps = SealedApps(selection: selection)
        ZStack {
            if on { StormCloud().frame(width: width * 1.4, height: h * 0.5).offset(y: -h * 0.44) }
            ZStack {
                if phase == .open {
                    Image("tome-seal-open").resizable().interpolation(.high).shadow(color: Color(hex: 0x2A1608, alpha: 0.3), radius: 9, y: 8)
                    Image("tome-seal-cover").resizable().interpolation(.high).overlay { if apps.count == 1 { GemIcon(width: width) { apps.icon(0, $0) } } }
                        .rotation3DEffect(.degrees(-48), axis: (x: 0, y: 1, z: 0), anchor: TomeArt.hinge, perspective: 0.4)
                } else {
                    TomePicture(art: TomeArt.seal, width: width, apps: apps)
                        .overlay { if phase == .none { GemIcon(width: width) { Image(systemName: "plus").font(.system(size: $0 * 0.62, weight: .bold)).foregroundStyle(BookInk.cream) } } }
                }
            }
            .frame(width: width, height: h).saturation(phase == .none ? 0.15 : 1).opacity(phase == .none ? 0.85 : 1)
            if on { Lightning(still: still).frame(width: width * 1.5, height: h * 1.26).offset(y: -h * 0.06).allowsHitTesting(false) }
        }
        .frame(width: width, height: h)
        .animation(still ? nil : .spring(response: 0.5, dampingFraction: 0.75), value: phase)
        .accessibilityHidden(true)
    }
}

/// Paper-cut storm behind the book.
private struct StormCloud: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            func puff(_ list: [(CGFloat, CGFloat, CGFloat)], _ c: Color) {
                var p = Path(); for (x, y, r) in list { p.addEllipse(in: CGRect(x: w * x - h * r, y: h * y - h * r, width: h * r * 2, height: h * r * 2)) }
                var up = ctx; up.addFilter(.shadow(color: Color(hex: 0x1F1A3A, alpha: 0.35), radius: 6, y: 3)); up.fill(p, with: .color(c))
            }
            puff([(0.3, 0.5, 0.24), (0.5, 0.43, 0.3), (0.72, 0.5, 0.25)], Color(hex: 0x8A93DA))
            puff([(0.16, 0.66, 0.2), (0.32, 0.6, 0.27), (0.55, 0.62, 0.3), (0.76, 0.6, 0.26), (0.9, 0.68, 0.17)], Color(hex: 0x5E68BE))
        }
        .accessibilityHidden(true)
    }
}

/// Bolts from the cloud. They crackle for a moment every few seconds; with Reduce Motion it is a still picture.
private struct Lightning: View {
    var still: Bool
    @Environment(\.scenePhase) private var scene
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 12, paused: still || scene != .active)) { tl in
            let t = still ? 1.5 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.4), strike = !still && t < 0.7
            Canvas { ctx, size in
                let seed = strike ? Int(t * 12) + 1 : 0
                let w = size.width, h = size.height
                func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * w, y: y * h) }
                // Two big bolts from the cloud, two small ones lower down
                for (i, b) in [(p(0.17, 0.13), p(0.06, 0.62), 11.0), (p(0.84, 0.13), p(0.92, 0.54), 11.0), (p(0.1, 0.68), p(0.17, 0.96), 6.0), (p(0.93, 0.7), p(0.86, 0.98), 6.0)].enumerated() {
                    let thick = b.2 * w / 224, heat = strike ? (Int(t * 12) + i) % 3 == 0 ? 0.35 : 1.0 : 1.0
                    let outer = bolt(b.0, b.1, seed * 7 + i * 3 + 2, thick), core = bolt(b.0, b.1, seed * 7 + i * 3 + 2, thick * 0.42)
                    var glow = ctx; glow.opacity = heat; glow.addFilter(.shadow(color: Color(hex: 0xFFC93C), radius: strike ? 10 : 5))
                    glow.fill(outer, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFD45A), Color(hex: 0xEE9A17)]), startPoint: b.0, endPoint: b.1))
                    var hot = ctx; hot.opacity = heat; hot.fill(core, with: .color(Color(hex: 0xFFF9DF)))
                }
            }
        }
        .accessibilityHidden(true)
    }
    /// A solid bolt: thick at the cloud, a needle at the tip, with one fork. The same seed always gives the same bolt.
    private func bolt(_ a: CGPoint, _ b: CGPoint, _ seed: Int, _ thick: CGFloat) -> Path {
        func r(_ i: Int) -> CGFloat { let v = sin(Double(seed * 131 + i * 71)) * 43758.5453; return CGFloat(v - v.rounded(.down)) }
        let dx = b.x - a.x, dy = b.y - a.y, len = max(1, hypot(dx, dy)), ux = dx / len, uy = dy / len, side: CGFloat = dx < 0 ? 1 : -1
        // f along the way, j to the side. Long strokes down, short ones back: that is what makes it read as lightning.
        func at(_ f: CGFloat, _ j: CGFloat) -> CGPoint { CGPoint(x: a.x + dx * f - uy * len * j * side, y: a.y + dy * f + ux * len * j * side) }
        let mid = [at(0, 0), at(0.36 + 0.05 * r(1), 0.09 + 0.04 * r(2)), at(0.31 + 0.04 * r(3), -0.06), at(0.7 + 0.05 * r(4), 0.05 + 0.04 * r(5)), at(0.65 + 0.03 * r(6), -0.05), at(1, 0)]
        let half = [thick * 0.5, thick * 0.5, thick * 0.42, thick * 0.34, thick * 0.28, 0]
        func edge(_ s: CGFloat) -> [CGPoint] { zip(mid, half).map { CGPoint(x: $0.x - uy * $1 * s, y: $0.y + ux * $1 * s) } }
        return Path { p in
            p.addLines(edge(1) + edge(-1).reversed()); p.closeSubpath()
            let s = mid[2]
            p.move(to: CGPoint(x: s.x, y: s.y - thick * 0.3)); p.addLine(to: CGPoint(x: s.x, y: s.y + thick * 0.3)); p.addLine(to: at(0.52, -0.17)); p.closeSubpath()
        }
    }
}
