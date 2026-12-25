import SwiftUI

// Every page is a place: a paper-cut scene fills the top of the screen, and one floating sheet of paper carries the words.

/// The colors of a place, from sky to ground. All light enough for ink text.
struct Place: Equatable {
    /// What stands between the hills. It tells the places apart, not only their color.
    enum Mark { case none, books, castle, arena, village, peaks, pines }
    var sky, far, near: Color
    var mark = Mark.none
    func with(_ m: Mark) -> Place { var p = self; p.mark = m; return p }
    static let sand = Place(sky: Color(hex: 0xF8E3AE), far: Color(hex: 0xF2D48C), near: Color(hex: 0xE8C06C))
    static let gold = Place(sky: Color(hex: 0xFBDD8E), far: Color(hex: 0xF6CC68), near: Color(hex: 0xEDB94A))
    static let blue = Place(sky: Color(hex: 0xC9D4FB), far: Color(hex: 0xB2C0F6), near: Color(hex: 0x9BADEE))
    static let plum = Place(sky: Color(hex: 0xDDD1F6), far: Color(hex: 0xCABBED), near: Color(hex: 0xB6A5E2))
    static let peach = Place(sky: Color(hex: 0xFCD2BC), far: Color(hex: 0xF6BA9E), near: Color(hex: 0xEEA384))
    static let green = Place(sky: Color(hex: 0xCDE7D3), far: Color(hex: 0xB1D7BC), near: Color(hex: 0x96C5A4))
    /// Every dragon lives somewhere. Same order as its stamp.
    static func dragon(_ stage: Int) -> Place { let i = (max(stage, 1) - 1) % 5; return [blue, gold, green, plum, peach][i].with([.peaks, .peaks, .pines, .peaks, .pines][i]) }
}

/// Two paper hills along the bottom edge, with the place's landmark standing between them.
struct PaperHills: View {
    var place: Place
    /// Room above the hills for the landmark.
    var rise: CGFloat = 0
    var size: CGFloat = 1
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height - rise
            var land = ctx; land.translateBy(x: 0, y: rise)
            func hill(_ r: CGRect, _ c: Color) {
                var up = land
                up.addFilter(.shadow(color: Color(hex: 0x2A1608, alpha: 0.2), radius: 9, x: 0, y: 1))
                up.fill(Path(ellipseIn: r), with: .color(c))
                land.fill(Path(ellipseIn: r), with: .linearGradient(Gradient(colors: [.white.opacity(0.38), .white.opacity(0)]), startPoint: CGPoint(x: 0, y: r.minY), endPoint: CGPoint(x: 0, y: r.minY + h * 0.5)))
            }
            // The landmark stands behind both hills, so its feet are always hidden.
            Landmark(place: place, size: self.size).draw(in: ctx, width: w, ground: rise + h * 0.34)
            hill(CGRect(x: w * 0.3, y: h * 0.06, width: w * 1.15, height: h * 2.4), place.far)
            hill(CGRect(x: -w * 0.42, y: h * 0.3, width: w * 1.3, height: h * 2.2), place.near)
        }
        .accessibilityHidden(true)
    }
}

/// Paper-cut landmarks. Drawn on a 390 point wide stage and tinted with the place's own colors, so words in front stay readable.
private struct Landmark {
    var place: Place
    var size: CGFloat = 1

    func draw(in base: GraphicsContext, width w: CGFloat, ground: CGFloat) {
        guard place.mark != .none else { return }
        let k = w / 390
        var c = base; c.translateBy(x: 0, y: ground); c.scaleBy(x: k, y: k); c.translateBy(x: 195 * (1 - size), y: 0); c.scaleBy(x: size, y: size)   // y = 0 is the ground, up is negative
        func cut(_ p: Path, _ color: Color, _ shade: Double = 0.18) {
            var up = c
            up.addFilter(.shadow(color: Color(hex: 0x2A1608, alpha: shade), radius: 5, x: 0, y: 1))
            up.fill(p, with: .color(color))
            let b = p.boundingRect
            c.fill(p, with: .linearGradient(Gradient(colors: [.white.opacity(0.34), .white.opacity(0.02)]), startPoint: CGPoint(x: b.midX, y: b.minY), endPoint: CGPoint(x: b.midX, y: b.maxY)))
        }
        func box(_ x: CGFloat, _ top: CGFloat, _ width: CGFloat, _ r: CGFloat = 0) -> Path { Path(roundedRect: CGRect(x: x, y: -top, width: width, height: top + 40), cornerRadius: r) }
        func roof(_ x: CGFloat, _ top: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Path {
            Path { p in p.move(to: CGPoint(x: x, y: -top)); p.addLine(to: CGPoint(x: x + width / 2, y: -top - height)); p.addLine(to: CGPoint(x: x + width, y: -top)); p.closeSubpath() }
        }
        func flag(_ x: CGFloat, _ top: CGFloat) {
            c.stroke(Path { $0.move(to: CGPoint(x: x, y: -top + 2)); $0.addLine(to: CGPoint(x: x, y: -top - 22)) }, with: .color(place.near), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            cut(Path { p in p.move(to: CGPoint(x: x, y: -top - 22)); p.addLine(to: CGPoint(x: x + 18, y: -top - 16)); p.addLine(to: CGPoint(x: x, y: -top - 9)); p.closeSubpath() }, .white.opacity(0.9), 0.1)
        }
        func window(_ x: CGFloat, _ top: CGFloat, _ width: CGFloat = 9, _ height: CGFloat = 14) {
            c.fill(Path(roundedRect: CGRect(x: x, y: -top, width: width, height: height), cornerSize: CGSize(width: width / 2, height: width / 2)), with: .color(Color(hex: 0xFFF6D8, alpha: 0.95)))
        }

        switch place.mark {
        case .none: break
        case .books:
            // A shelf of giant books on the horizon. One leans, as they do.
            for (x, top, width, tone) in [(256.0, 84.0, 22.0, 0), (280, 104, 26, 1), (308, 74, 18, 0)] as [(CGFloat, CGFloat, CGFloat, Int)] { book(x, top, width, tone == 0 ? place.far : place.near, cut) }
            var lean = c; lean.translateBy(x: 341, y: 10); lean.rotate(by: .degrees(13))
            let l = CGRect(x: -11, y: -106, width: 22, height: 130)
            var up = lean; up.addFilter(.shadow(color: Color(hex: 0x2A1608, alpha: 0.18), radius: 5, x: 0, y: 1))
            up.fill(Path(roundedRect: l, cornerRadius: 5), with: .color(place.far))
            for y in [CGFloat(-95), -89, -28] { lean.fill(Path(CGRect(x: -11, y: y, width: 22, height: 2.5)), with: .color(.white.opacity(0.7))) }
            book(366, 92, 24, place.near, cut)
        case .castle:
            cut(box(66, 52, 258), place.far)
            for x in stride(from: CGFloat(66), to: 320, by: 21) { cut(box(x, 61, 12), place.far, 0) }
            for (x, top, width) in [(48.0, 92.0, 40.0), (302, 92, 40)] as [(CGFloat, CGFloat, CGFloat)] {
                cut(box(x, top, width), place.far); cut(roof(x - 7, top, width + 14, 44), place.near); window(x + width / 2 - 4.5, top - 18); flag(x + width / 2, top + 42)
            }
            for (x, top, width) in [(112.0, 126.0, 34.0), (244, 126, 34)] as [(CGFloat, CGFloat, CGFloat)] {
                cut(box(x, top, width), place.far); cut(roof(x - 6, top, width + 12, 40), place.near); window(x + width / 2 - 4.5, top - 18)
            }
        case .arena:
            // Two rows of arches, higher at the sides so the winners stand in the open.
            for (x, top) in [(-12.0, 124.0), (43, 104), (292, 104), (347, 124)] as [(CGFloat, CGFloat)] {
                cut(box(x, top, 56, 3), place.far)
                c.fill(Path(CGRect(x: x, y: -top + 12, width: 56, height: 3)), with: .color(.white.opacity(0.55)))
                for (dx, dy) in [(7.0, 26.0), (31, 26), (7, 74), (31, 74)] as [(CGFloat, CGFloat)] {
                    c.fill(Path(roundedRect: CGRect(x: x + dx, y: -top + dy, width: 18, height: 34), cornerSize: CGSize(width: 9, height: 9)), with: .color(place.near.opacity(0.75)))
                }
                flag(x + 28, top)
            }
        case .village:
            // Every house wears a wizard's hat.
            for (x, top, width, h) in [(-10.0, 34.0, 52.0, 52.0), (50, 50, 40, 60), (98, 28, 50, 46), (156, 42, 38, 58), (318, 46, 44, 60), (362, 30, 50, 48)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                cut(box(x, top, width, 2), place.far); window(x + width / 2 - 5, top - 9, 10, 15)
                cut(Path { p in   // a bent tip
                    p.move(to: CGPoint(x: x - 8, y: -top)); p.addQuadCurve(to: CGPoint(x: x + width * 0.62, y: -top - h), control: CGPoint(x: x + width * 0.32, y: -top - h * 0.35))
                    p.addQuadCurve(to: CGPoint(x: x + width + 8, y: -top), control: CGPoint(x: x + width * 0.68, y: -top - h * 0.4)); p.closeSubpath()
                }, place.near)
            }
        case .peaks:
            for (x, width, height, tone) in [(-40.0, 200.0, 118.0, 0), (250, 210, 150, 0), (120, 170, 92, 1), (-90, 170, 74, 1)] as [(CGFloat, CGFloat, CGFloat, Int)] {
                cut(roof(x, -30, width, height + 30), tone == 0 ? place.far : place.near)
                let tip = CGPoint(x: x + width / 2, y: 30 - height - 30), s = width / 2 / (height + 30) * 26
                cut(Path { p in p.move(to: tip); p.addLine(to: CGPoint(x: tip.x + s, y: tip.y + 26)); p.addLine(to: CGPoint(x: tip.x + s * 0.3, y: tip.y + 19)); p.addLine(to: CGPoint(x: tip.x - s * 0.25, y: tip.y + 28)); p.addLine(to: CGPoint(x: tip.x - s, y: tip.y + 26)); p.closeSubpath() }, .white.opacity(0.85), 0)
            }
        case .pines:
            for (x, s, tone) in [(6.0, 1.0, 0), (46, 1.35, 1), (92, 0.85, 0), (298, 0.9, 0), (338, 1.4, 1), (380, 1.05, 0)] as [(CGFloat, CGFloat, Int)] {
                for i in 0..<3 {
                    let y = CGFloat(i) * 27 * s, half = (30 - CGFloat(i) * 7) * s
                    cut(Path { p in p.move(to: CGPoint(x: x - half, y: -y + 18)); p.addLine(to: CGPoint(x: x, y: -y - 32 * s)); p.addLine(to: CGPoint(x: x + half, y: -y + 18)); p.closeSubpath() }, tone == 0 ? place.far : place.near, 0.14)
                }
            }
        }

        func book(_ x: CGFloat, _ top: CGFloat, _ width: CGFloat, _ color: Color, _ cut: (Path, Color, Double) -> Void) {
            cut(box(x, top, width, 5), color, 0.18)
            for y in [top - 12, top - 18, 22] { c.fill(Path(CGRect(x: x, y: -y, width: width, height: 2.5)), with: .color(.white.opacity(0.7))) }
        }
    }
}

/// A whole-screen place for pages without a sheet: setup, paywall, a new dragon.
struct PaperWorld: View {
    var place: Place = .sand
    var hills: CGFloat = 0.3
    var body: some View {
        GeometryReader { g in
            place.sky.overlay(alignment: .bottom) { PaperHills(place: place, rise: 150).frame(height: g.size.height * hills + 150) }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

// MARK: - The page

private struct OnSheetKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// Inside the sheet, a section is just space and a title. No box in a box.
    var onSheet: Bool { get { self[OnSheetKey.self] } set { self[OnSheetKey.self] = newValue } }
}

/// Hero in its scene, then the sheet that floats over the scene's lower edge.
struct WorldPage<Hero: View, Scene: View, C: View>: View {
    var sky: Color
    /// Ground left visible under the hero, for things that sit on the edge of the sheet.
    var ground: CGFloat = 0
    var dock = true
    @ViewBuilder var hero: Hero
    @ViewBuilder var scene: Scene
    @ViewBuilder var content: C
    private let lap: CGFloat = 34
    @Environment(\.accessibilityReduceMotion) private var still

    private var start: UnitPoint {
        #if DEBUG
        // For screenshots: -bottom, or -bookScroll 0.4
        if ProcessInfo.processInfo.arguments.contains("-bottom") { return .bottom }
        return UnitPoint(x: 0.5, y: UserDefaults.standard.double(forKey: "bookScroll"))
        #else
        return .top
        #endif
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) { hero }
                    .padding(.horizontal, BookPage.margin).padding(.top, 8).padding(.bottom, lap + ground)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(alignment: .bottom) { scene }
                    // The world stays behind while the sheet slides over it.
                    .visualEffect { [still] c, p in c.offset(y: still ? 0 : max(0, -p.frame(in: .scrollView).minY) * 0.32) }
                    .background { sky.padding(.top, -700) }   // sky behind the clock, and when the page is pulled down
                VStack(alignment: .leading, spacing: 0) { content }
                    .environment(\.onSheet, true)
                    .padding(.horizontal, BookPage.margin + 4).padding(.top, 22).padding(.bottom, dock ? BookPage.dockRoom + 24 : 24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        UnevenRoundedRectangle(topLeadingRadius: lap, topTrailingRadius: lap, style: .continuous).fill(Color.sheet)
                            .overlay(alignment: .top) { UnevenRoundedRectangle(topLeadingRadius: lap, topTrailingRadius: lap, style: .continuous).strokeBorder(LinearGradient(colors: [.white, .white.opacity(0)], startPoint: .top, endPoint: .bottom), lineWidth: 2).frame(height: 90) }
                            .shadow(color: Color(hex: 0x2A1608, alpha: 0.24), radius: 18, y: -5)
                            .padding(.bottom, -900)   // paper goes on below the last line
                    }
                    .padding(.top, -lap)
            }
        }
        .fontDesign(nil)
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(start)
        .background(Color.sheet)
        .overlay(alignment: .bottom) {
            // Words fade out before they reach the glass bar.
            if dock {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    LinearGradient(colors: [Color.sheet.opacity(0), Color.sheet.opacity(0.94), .sheet], startPoint: .top, endPoint: .bottom).frame(height: BookPage.dockRoom + fit(34, 8))
                }
                .ignoresSafeArea().allowsHitTesting(false)
            } else {
                LinearGradient(colors: [Color.sheet.opacity(0), .sheet], startPoint: .top, endPoint: .bottom).frame(height: 30).allowsHitTesting(false)
            }
        }
    }
}

/// Picture heights: `big` on a normal iPhone, `small` on the shortest one or with extra large text,
/// so the first button is on screen without scrolling.
func fit(_ big: CGFloat, _ small: CGFloat) -> CGFloat {
    let room = UIScreen.main.bounds.height - (TextScale.factor - 1) * 620
    return (small + (big - small) * min(1, max(0, (room - 667) / (844 - 667)))).rounded()
}

/// Title of a place: one big name and one quiet line, on the sky.
struct PlaceTitle: View {
    var title: String
    var line: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.bookSerif(40, .heavy)).kerning(-1).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
            Text(line).font(.bookSans(BookSize.body, .medium)).foregroundStyle(Color.onSky).fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension Color {
    /// The paper that carries the words.
    static let sheet = Color(hex: 0xFFFDF9)
    /// Quiet text on a colored sky. Gray would look dirty there.
    static let onSky = Color.ink.opacity(0.84)
}
