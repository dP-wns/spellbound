import SwiftUI

// Player pictures for ranks, clans and friends. Three ideas behind one view.
// Everything is drawn from the name (and stage), so the same player always looks the same.
// One Canvas per picture: no blur, no timers, no files to load except the dragon art.

/// People are little wizards. Clans show the dragon they took down.
struct PlayerAvatar: View {
    var name: String
    var size: CGFloat = 44
    var clan = false
    var body: some View {
        Group { if clan { ClanTrophy(name: name, size: size) } else { WizardFace(look: WizardLook(name: name)) } }
            .frame(width: size, height: size)
            .accessibilityHidden(true)   // the name is read next to it
    }
}

// MARK: - Steady randomness

/// Picks things from a name. Written by hand because String.hashValue changes at every launch.
private struct NameDice {
    private var state: UInt64
    init(_ name: String, salt: UInt64) {
        var plain = name.precomposedStringWithCanonicalMapping.lowercased()
        for mark in [" (you)", " (yours)"] where plain.hasSuffix(mark) { plain.removeLast(mark.count) }   // your own row adds these
        var h: UInt64 = 0xCBF2_9CE4_8422_2325 ^ salt
        for b in plain.utf8 { h = (h ^ UInt64(b)) &* 0x100_0000_01B3 }
        state = h
    }
    mutating func roll(_ n: Int) -> Int {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return Int((z ^ (z >> 31)) % UInt64(n))
    }
    mutating func pick<T>(_ list: [T]) -> T { list[roll(list.count)] }
}

// MARK: - Drawing tools. Every picture is drawn on a 100 × 100 page.

private let inkLine = Color(hex: 0x2A2140)
private let paper = Color(hex: 0xFFF6E3)

private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
private func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
}
private func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path { oval(x, y, r, r) }
private func curve(_ a: CGPoint, _ c: CGPoint, _ b: CGPoint) -> Path {
    Path { $0.move(to: a); $0.addQuadCurve(to: b, control: c) }
}
private func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, points: Int = 5, inner: CGFloat = 0.48) -> Path {
    Path { p in
        for i in 0..<(points * 2) {
            let a = CGFloat(i) * .pi / CGFloat(points) - .pi / 2, d = i % 2 == 0 ? r : r * inner
            let q = pt(x + cos(a) * d, y + sin(a) * d)
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath()
    }
}
private func sparkle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
    Path { p in
        p.move(to: pt(x, y - r))
        for q in [pt(x + r, y), pt(x, y + r), pt(x - r, y), pt(x, y - r)] { p.addQuadCurve(to: q, control: pt(x, y)) }
        p.closeSubpath()
    }
}
private func moon(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
    dot(x, y, r).subtracting(dot(x + r * 0.44, y - r * 0.26, r * 0.84))
}

private extension GraphicsContext {
    func line(_ p: Path, _ c: Color, _ w: CGFloat) {
        stroke(p, with: .color(c), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
    }
    /// The sticker look of the dragons and the wizard: dark outline, flat color, shade on the right.
    func sticker(_ parts: [Path], _ tone: Tone, shade: CGFloat = 4, outline: CGFloat = 2.3) {
        for p in parts { line(p, inkLine, outline * 2) }
        for p in parts {
            fill(p, with: .color(tone.dark))
            var c = self
            c.clip(to: p)
            c.fill(p.offsetBy(dx: -shade, dy: -shade * 0.35), with: .color(tone.base))
        }
    }
    func soft(_ p: Path, _ colors: [Color], from: CGPoint, to: CGPoint) {
        fill(p, with: .linearGradient(Gradient(colors: colors), startPoint: from, endPoint: to))
    }
    /// The small shadow a floating disc throws on the page. A gradient, not a blur.
    func floor(_ r: CGFloat) {
        var c = self
        c.translateBy(x: 50, y: 92); c.scaleBy(x: 1, y: 0.2)
        c.fill(dot(0, 0, r), with: .radialGradient(Gradient(colors: [inkLine.opacity(0.27), inkLine.opacity(0)]),
                                                   center: .zero, startRadius: r * 0.45, endRadius: r))
    }
}

private struct Tone {
    var base: Color, dark: Color
    init(_ b: UInt32, _ d: UInt32) { base = Color(hex: b); dark = Color(hex: d) }
}

/// Draws on the 100 × 100 page at any size.
private struct Page: View {
    var draw: (GraphicsContext) -> Void
    var body: some View {
        Canvas { ctx, size in
            var c = ctx
            c.scaleBy(x: size.width / 100, y: size.height / 100)
            draw(c)
        }
    }
}

// MARK: - 1. Wizards

private struct WizardLook {
    enum Hat: CaseIterable { case bentRight, bentLeft, tall, droopy, crumpled }
    enum Hair: CaseIterable { case short, bob, long, curly, braids, spiky, puffs, tucked }
    enum Fringe: CaseIterable { case none, straight, swept, parted, curls }
    enum Eyes: CaseIterable { case round, sparkly, happy, calm }
    enum Mouth: CaseIterable { case smile, grin, smirk, tiny }
    enum Extra: CaseIterable { case glasses, freckles, beard, cheekStar, earring, mustache, scarf, plain }
    enum Badge: CaseIterable { case moon, star, dots, patch, leaf }

    var skin: Tone, hairTone: Tone, hat: Tone, robe: Tone, trim: Tone, back: [Color], iris: Color
    var hatShape: Hat, hair: Hair, fringe: Fringe, eyes: Eyes, mouth: Mouth, extra: Extra, badge: Badge
    var deepSkin: Bool

    private static let skins = [Tone(0xFBE0C6, 0xEDBE9A), Tone(0xF3CBA4, 0xDFA477), Tone(0xDDA878, 0xC08350),
                                Tone(0xBC8255, 0x99623A), Tone(0x95613F, 0x74462B), Tone(0x744933, 0x583322)]
    private static let hairs = [Tone(0x51467A, 0x3A3060), Tone(0x7A4B33, 0x5B3422), Tone(0xB4472C, 0x8A2A15), Tone(0xE0913A, 0xBC6A1E),
                                Tone(0xF0CC7A, 0xD6A548), Tone(0xD9D5E2, 0xB3ACC4), Tone(0x8FA2E8, 0x6A7FD0), Tone(0xE59AA0, 0xC86F7C)]
    private static let cloths = [Tone(0x2F4BB8, 0x1D3187), Tone(0xCF5035, 0x9A2C17), Tone(0xE5AE3C, 0xBE8220), Tone(0x3B8560, 0x23603F),
                                 Tone(0x7C58B0, 0x573787), Tone(0x348F98, 0x1F6770), Tone(0x453A68, 0x2F2650), Tone(0xD97C8B, 0xB4546A)]
    private static let backs: [[UInt32]] = [[0xE3E9FF, 0xAFBDF0], [0xFFE2D6, 0xF0A993], [0xFFF0C9, 0xEFCB7C], [0xDFF1E0, 0xA6CFAE], [0xEEE3FA, 0xC5B0E2]]
    /// The page color that fights with each hat color, so hat and page never blend.
    private static let clash = [0, 1, 2, 3, 4, 3, 4, 1]

    init(name: String) {
        var d = NameDice(name, salt: 2964)   // this salt spreads the sample names evenly
        let s = d.roll(Self.skins.count), h = d.roll(Self.cloths.count)
        skin = Self.skins[s]; deepSkin = s >= 4
        hat = Self.cloths[h]
        robe = Self.cloths[(h + 1 + d.roll(Self.cloths.count - 1)) % Self.cloths.count]
        trim = h == 2 ? Tone(0xFBF0D8, 0xE4CFA4) : d.pick([Tone(0xF2C25A, 0xCB9430), Tone(0xFBF0D8, 0xE4CFA4)])
        let b = (Self.clash[h] + 1 + d.roll(Self.backs.count - 1)) % Self.backs.count
        back = Self.backs[b].map { Color(hex: $0) }
        let k = d.roll(Self.hairs.count)
        hairTone = Self.hairs[k == 1 && s >= 3 ? 0 : k]   // brown hair would vanish on brown skin
        iris = Color(hex: d.pick([0x2F4BB8, 0x6B4226, 0x2F7048, 0x573787]))
        hatShape = d.pick(Hat.allCases); hair = d.pick(Hair.allCases); fringe = d.pick(Fringe.allCases)
        eyes = d.pick(Eyes.allCases); mouth = d.pick(Mouth.allCases); extra = d.pick(Extra.allCases); badge = d.pick(Badge.allCases)
        // Thin dark lines vanish on the deepest skin tones, so those faces get open eyes and an open smile.
        if deepSkin { if eyes == .happy { eyes = .sparkly }; if mouth != .grin { mouth = d.roll(2) == 0 ? .grin : .smile } }
        if hair == .tucked { fringe = .none } else if fringe == .none && hair == .short { fringe = .swept }
    }
}

private struct WizardFace: View {
    var look: WizardLook

    var body: some View {
        Page { ctx in
            let disc = dot(50, 53, 41)
            ctx.floor(40)
            // The glass disc behind the figure.
            ctx.soft(disc, look.back, from: pt(50, 12), to: pt(50, 94))
            ctx.fill(disc, with: .radialGradient(Gradient(colors: [.white.opacity(0.75), .white.opacity(0)]), center: pt(38, 24), startRadius: 0, endRadius: 44))
            ctx.line(disc, look.back[1], 1.2)
            // The figure stays inside the disc below and may stand out of it above.
            var c = ctx
            c.clip(to: Path { p in p.addPath(disc); p.addRect(CGRect(x: -10, y: -10, width: 120, height: 63)) })
            backHair(c); robe(c); head(c); face(c); fringe(c); frontHair(c)
            hat(ctx)
            // Glass edge in front, only around the lower half.
            let rim = Path { $0.addArc(center: pt(50, 53), radius: 40.2, startAngle: .degrees(22), endAngle: .degrees(158), clockwise: false) }
            ctx.line(rim, .white.opacity(0.75), 1.7)
            ctx.line(Path { $0.addArc(center: pt(50, 53), radius: 41.2, startAngle: .degrees(4), endAngle: .degrees(176), clockwise: false) }, inkLine.opacity(0.28), 0.8)
        }
    }

    private func backHair(_ c: GraphicsContext) {
        var parts: [Path] = []
        switch look.hair {
        case .short: parts = [Path(roundedRect: CGRect(x: 27.5, y: 42, width: 45, height: 25), cornerRadius: 9)]
        case .bob: parts = [Path(roundedRect: CGRect(x: 23.5, y: 40, width: 53, height: 38), cornerRadius: 15)]
        case .long:
            parts = [Path { p in
                p.move(to: pt(27, 44)); p.addCurve(to: pt(19, 98), control1: pt(17, 60), control2: pt(27, 78))
                p.addLine(to: pt(81, 98)); p.addCurve(to: pt(73, 44), control1: pt(73, 78), control2: pt(83, 60)); p.closeSubpath()
            }]
        case .curly:
            parts = [(28, 49, 7), (24, 58, 7.5), (24.5, 68, 7.5), (30, 76, 7), (72, 49, 7), (76, 58, 7.5), (75.5, 68, 7.5), (70, 76, 7), (50, 60, 24)].map { dot($0.0, $0.1, $0.2) }
        case .spiky:
            parts = [Path { p in
                p.move(to: pt(30, 42))
                for q in [pt(19, 53), pt(26, 55), pt(18, 64), pt(27, 65), pt(24, 74), pt(34, 72), pt(66, 72), pt(76, 74), pt(73, 65), pt(82, 64), pt(74, 55), pt(81, 53), pt(70, 42)] { p.addLine(to: q) }
                p.closeSubpath()
            }]
        case .puffs: parts = [dot(23, 57, 9.4), dot(77, 57, 9.4), Path(roundedRect: CGRect(x: 27, y: 42, width: 46, height: 24), cornerRadius: 9)]
        case .braids: parts = [Path(roundedRect: CGRect(x: 26, y: 42, width: 48, height: 30), cornerRadius: 11)]
        case .tucked: return
        }
        c.sticker(parts, look.hairTone)
    }

    /// Hair that falls in front of the shoulders.
    private func frontHair(_ c: GraphicsContext) {
        guard look.hair == .braids else { return }
        for x: CGFloat in [26, 74] {
            c.sticker([oval(x, 71, 5, 5), oval(x, 78.5, 4.8, 4.8), oval(x, 85.5, 4.2, 4.6)], look.hairTone, shade: 2.4, outline: 2)
            c.sticker([Path(roundedRect: CGRect(x: x - 3.4, y: 88, width: 6.8, height: 3.2), cornerRadius: 1.4)], look.trim, shade: 1, outline: 1.2)
        }
    }

    private func robe(_ c: GraphicsContext) {
        c.sticker([Path { p in
            p.move(to: pt(9, 106)); p.addCurve(to: pt(39, 78), control1: pt(12, 88), control2: pt(26, 81))
            p.addLine(to: pt(61, 78)); p.addCurve(to: pt(91, 106), control1: pt(74, 81), control2: pt(88, 88)); p.closeSubpath()
        }], look.robe, shade: 7)
        if look.extra == .scarf {
            c.sticker([Path(roundedRect: CGRect(x: 58, y: 82, width: 9, height: 18), cornerRadius: 3), Path(roundedRect: CGRect(x: 31, y: 76, width: 38, height: 10.5), cornerRadius: 5.2)], look.trim, shade: 3, outline: 2)
            for x: CGFloat in [39, 47, 55] { c.line(curve(pt(x, 78.5), pt(x + 1.6, 81), pt(x + 0.6, 84.5)), look.trim.dark, 1.4) }
        } else {
            for m: CGFloat in [1, -1] {   // two collar wings and a clasp
                c.sticker([Path { p in
                    p.move(to: pt(50, 89)); p.addLine(to: pt(50 - 19 * m, 85)); p.addLine(to: pt(50 - 13 * m, 75)); p.addLine(to: pt(50, 78)); p.closeSubpath()
                }], look.trim, shade: 1.5, outline: 2)
            }
            c.sticker([sparkle(50, 89.5, 4.6)], Tone(0xFFF6E3, 0xF2C25A), shade: 1, outline: 1.5)
        }
    }

    private var headShape: Path {
        Path { p in
            p.move(to: pt(50, 40))
            p.addCurve(to: pt(70.5, 60), control1: pt(63, 40), control2: pt(70.5, 48))
            p.addCurve(to: pt(50, 80), control1: pt(70.5, 72), control2: pt(61, 80))
            p.addCurve(to: pt(29.5, 60), control1: pt(39, 80), control2: pt(29.5, 72))
            p.addCurve(to: pt(50, 40), control1: pt(29.5, 48), control2: pt(37, 40)); p.closeSubpath()
        }
    }

    private func head(_ c: GraphicsContext) {
        c.sticker([dot(29.5, 63, 4.2), dot(70.5, 63, 4.2)], look.skin, shade: 1.5, outline: 2)
        c.sticker([headShape], look.skin, shade: 3.6)
        if look.extra == .earring {
            for x: CGFloat in [28.4, 71.6] { c.sticker([dot(x, 69.4, 2)], Tone(0xF2C25A, 0xCB9430), shade: 0.8, outline: 1.2) }
        }
    }

    private func face(_ c: GraphicsContext) {
        let blush = Color(hex: look.deepSkin ? 0xD0563C : 0xE8735A)
        for x: CGFloat in [35.4, 64.6] { c.fill(oval(x, 69, 4, 2.5), with: .color(blush.opacity(look.deepSkin ? 0.5 : 0.42))) }
        if look.extra == .freckles {
            let f = look.skin.dark
            for (x, y) in [(43.5, 67.6), (46.3, 69), (53.7, 69), (56.5, 67.6), (41, 69.8), (59, 69.8)] as [(CGFloat, CGFloat)] { c.fill(dot(x, y, 0.95), with: .color(f)) }
        }
        beard(c)
        for x: CGFloat in [41, 59] { eye(c, x) }
        // A tiny nose keeps the face soft.
        c.line(curve(pt(48.8, 67.4), pt(50, 68.6), pt(51.2, 67.4)), look.skin.dark, 1.5)
        mouth(c)
        if look.extra == .cheekStar { c.sticker([star(65.6, 69.6, 3.4)], Tone(0xF7CE68, 0xE5AE3C), shade: 0.8, outline: 1.1) }
        if look.extra == .glasses {
            for x: CGFloat in [41, 59] {
                c.fill(dot(x, 63, 7.4), with: .color(.white.opacity(0.22)))
                c.line(dot(x, 63, 7.4), look.deepSkin ? Color(hex: 0xF2C25A) : inkLine, 1.7)
                c.line(curve(pt(x - 4.6, 60.4), pt(x - 3.6, 58.2), pt(x - 1.2, 57.8)), .white.opacity(0.9), 1.1)
            }
            c.line(curve(pt(48.2, 62.4), pt(50, 61), pt(51.8, 62.4)), look.deepSkin ? Color(hex: 0xF2C25A) : inkLine, 1.7)
        }
    }

    private func eye(_ c: GraphicsContext, _ x: CGFloat) {
        let out: CGFloat = x < 50 ? -1 : 1, y: CGFloat = 63
        switch look.eyes {
        case .happy:
            c.line(curve(pt(x - 4, y + 1.4), pt(x, y - 4.6), pt(x + 4, y + 1.4)), inkLine, 2.3)
        case .calm:
            c.fill(oval(x, y, 4.5, 5), with: .color(paper)); c.fill(oval(x - out * 0.5, y + 0.6, 3.2, 3.9), with: .color(inkLine))
            c.fill(dot(x - 1.3, y - 1, 1.2), with: .color(.white))
            c.line(curve(pt(x - 4.7, y - 1.6), pt(x, y - 5.6), pt(x + 4.7, y - 1.6)), inkLine, 2.1)
        case .round, .sparkly:
            c.fill(oval(x, y, 4.7, 5.6), with: .color(paper)); c.line(oval(x, y, 4.7, 5.6), inkLine, 1.3)
            if look.eyes == .sparkly {
                c.fill(oval(x - out * 0.4, y + 0.4, 3.9, 4.8), with: .color(look.iris)); c.fill(oval(x - out * 0.4, y + 0.1, 2.4, 3.2), with: .color(inkLine))
            } else { c.fill(oval(x - out * 0.5, y + 0.4, 3.6, 4.5), with: .color(inkLine)) }
            c.fill(dot(x - 1.4, y - 1.6, 1.5), with: .color(.white)); c.fill(dot(x + 1.3, y + 2, 0.75), with: .color(.white.opacity(0.9)))
        }
    }

    private func mouth(_ c: GraphicsContext) {
        let y: CGFloat = look.extra == .mustache ? 74 : 72.4
        switch look.mouth {
        case .smile: c.line(curve(pt(45.8, y), pt(50, y + 4), pt(54.2, y)), look.deepSkin ? Color(hex: 0x2B1511) : inkLine, 1.9)
        case .smirk: c.line(curve(pt(46.4, y + 0.8), pt(51.4, y + 3.2), pt(54.4, y - 0.8)), inkLine, 1.9)
        case .tiny: c.line(curve(pt(47.8, y + 0.2), pt(50, y + 2.6), pt(52.2, y + 0.2)), inkLine, 1.9)
        case .grin:
            let m = Path { p in p.move(to: pt(44.8, y - 0.6)); p.addQuadCurve(to: pt(55.2, y - 0.6), control: pt(50, y + 0.6)); p.addQuadCurve(to: pt(44.8, y - 0.6), control: pt(50, y + 9)); p.closeSubpath() }
            c.fill(m, with: .color(Color(hex: 0x7A2130)))
            var k = c; k.clip(to: m)
            k.fill(oval(50, y + 5, 3.2, 2.2), with: .color(Color(hex: 0xEE8A78)))
            k.fill(Path(CGRect(x: 44, y: y - 2, width: 12, height: 2.9)), with: .color(paper))
            c.line(m, inkLine, 1.3)
        }
    }

    private func beard(_ c: GraphicsContext) {
        if look.extra == .beard {
            c.sticker([Path { p in
                p.move(to: pt(31, 67)); p.addCurve(to: pt(43, 70), control1: pt(34, 73), control2: pt(38, 71))
                p.addQuadCurve(to: pt(57, 70), control: pt(50, 67.6)); p.addCurve(to: pt(69, 67), control1: pt(62, 71), control2: pt(66, 73))
                p.addCurve(to: pt(59, 85), control1: pt(69.5, 77), control2: pt(65.5, 82)); p.addQuadCurve(to: pt(50, 90), control: pt(55, 85.5))
                p.addQuadCurve(to: pt(41, 85), control: pt(45, 85.5)); p.addCurve(to: pt(31, 67), control1: pt(34.5, 82), control2: pt(30.5, 77)); p.closeSubpath()
            }], look.hairTone, shade: 3, outline: 1.8)
            c.fill(oval(50, 74.2, 6.6, 4), with: .color(look.skin.base))
        } else if look.extra == .mustache {
            for m: CGFloat in [1, -1] {
                c.sticker([Path { p in
                    p.move(to: pt(50, 69.6)); p.addCurve(to: pt(50 + 12 * m, 70.4), control1: pt(50 + 4 * m, 68), control2: pt(50 + 8 * m, 72.6))
                    p.addCurve(to: pt(50, 73), control1: pt(50 + 9 * m, 76), control2: pt(50 + 3 * m, 75)); p.closeSubpath()
                }], look.hairTone, shade: 1.2, outline: 1.1)
            }
        }
    }

    private func fringe(_ c: GraphicsContext) {
        var parts: [Path] = []
        switch look.fringe {
        case .none: break
        case .straight:
            parts = [Path { p in
                p.move(to: pt(31, 44)); p.addLine(to: pt(31, 56)); p.addQuadCurve(to: pt(69, 56), control: pt(50, 59)); p.addLine(to: pt(69, 44)); p.closeSubpath()
            }]
        case .swept:
            parts = [Path { p in
                p.move(to: pt(30, 44)); p.addLine(to: pt(30, 58.5)); p.addCurve(to: pt(62, 49), control1: pt(35, 55), control2: pt(52, 55.5))
                p.addQuadCurve(to: pt(70, 59), control: pt(68, 53)); p.addLine(to: pt(70, 44)); p.closeSubpath()
            }]
        case .parted:
            parts = [Path { p in p.move(to: pt(50, 44)); p.addCurve(to: pt(30, 64), control1: pt(47, 57), control2: pt(33, 53)); p.addLine(to: pt(29, 44)); p.closeSubpath() },
                     Path { p in p.move(to: pt(50, 44)); p.addCurve(to: pt(70, 64), control1: pt(53, 57), control2: pt(67, 53)); p.addLine(to: pt(71, 44)); p.closeSubpath() }]
        case .curls: parts = [dot(33, 54, 4.6), dot(40.5, 53.4, 4.6), dot(48.5, 53, 4.6), dot(57, 53.2, 4.6), dot(65.5, 54, 4.6)]
        }
        guard !parts.isEmpty else { return }
        c.sticker(parts, look.hairTone, shade: 2, outline: 1.8)
    }

    private var cone: Path {
        Path { p in
            p.move(to: pt(30.5, 43))
            switch look.hatShape {
            case .bentRight, .bentLeft:
                p.addCurve(to: pt(57, 8), control1: pt(36, 29), control2: pt(41, 14)); p.addQuadCurve(to: pt(75, 11), control: pt(68, 3.5))
                p.addQuadCurve(to: pt(63.5, 21), control: pt(64.5, 12)); p.addCurve(to: pt(69.5, 43), control1: pt(63.5, 29), control2: pt(66.5, 36))
            case .tall:
                p.addCurve(to: pt(47, 7), control1: pt(38, 31), control2: pt(43.5, 18)); p.addQuadCurve(to: pt(53, 7), control: pt(50, 1.5))
                p.addCurve(to: pt(69.5, 43), control1: pt(56.5, 18), control2: pt(62, 31))
            case .droopy:
                p.addCurve(to: pt(54, 11), control1: pt(33, 25), control2: pt(41, 11)); p.addCurve(to: pt(83, 30), control1: pt(70, 11), control2: pt(80, 18))
                p.addQuadCurve(to: pt(66.5, 27), control: pt(74, 23)); p.addQuadCurve(to: pt(69.5, 43), control: pt(67, 36))
            case .crumpled:
                p.addCurve(to: pt(38, 25), control1: pt(31, 35), control2: pt(38, 32)); p.addCurve(to: pt(59, 5), control1: pt(37, 14), control2: pt(47, 6))
                p.addQuadCurve(to: pt(64, 9), control: pt(65, 4.5)); p.addCurve(to: pt(61, 23), control1: pt(56, 13), control2: pt(57, 18)); p.addCurve(to: pt(69.5, 43), control1: pt(68, 28), control2: pt(67, 36))
            }
            p.addQuadCurve(to: pt(30.5, 43), control: pt(50, 50)); p.closeSubpath()
        }
    }

    private func hat(_ ctx: GraphicsContext) {
        var c = ctx
        if look.hatShape == .bentLeft { c.translateBy(x: 100, y: 0); c.scaleBy(x: -1, y: 1) }
        c.translateBy(x: 0, y: -2.6)
        // Shade of the brim on the face, then brim, cone and band.
        var s = c; s.clip(to: headShape); s.fill(oval(50, 49.5, 33, 7.8), with: .color(inkLine.opacity(0.2)))
        c.sticker([oval(50, 45, 34, 7.4)], Tone2.brim(look.hat), shade: 0)
        c.line(curve(pt(21, 44.6), pt(30, 50), pt(46, 50.6)), .white.opacity(0.28), 1.5)
        c.translateBy(x: 0, y: 43 * 0.08); c.scaleBy(x: 1, y: 0.92)
        c.sticker([cone], look.hat, shade: 6)
        var k = c; k.clip(to: cone)
        k.line(curve(pt(26, 38.6), pt(50, 47.6), pt(74, 38.6)), inkLine, 9)
        k.line(curve(pt(26, 38.6), pt(50, 47.6), pt(74, 38.6)), look.trim.base, 5.6)
        k.line(curve(pt(60, 42.6), pt(67, 41.4), pt(74, 38.6)), look.trim.dark, 5.6)
        let shine: Path = look.hatShape == .droopy ? curve(pt(38.5, 28), pt(42, 18), pt(51, 15.4)) : look.hatShape == .crumpled ? curve(pt(42.6, 22), pt(43.4, 14), pt(51, 10.6)) : curve(pt(38.6, 31), pt(42.5, 23), pt(47.4, 16))
        k.line(shine, .white.opacity(0.45), 1.9)
        c.sticker([look.badge == .star ? star(50, 42.6, 5) : Path { p in p.move(to: pt(50, 37.4)); p.addLine(to: pt(54.4, 42.8)); p.addLine(to: pt(50, 48.2)); p.addLine(to: pt(45.6, 42.8)); p.closeSubpath() }],
                  look.trim.base == Tone(0xF2C25A, 0xCB9430).base ? Tone(0xFFF6E3, 0xE4CFA4) : Tone(0xF2C25A, 0xCB9430), shade: 1.4, outline: 1.5)
        if look.hatShape == .droopy { c.sticker([dot(83.5, 32, 4.4)], look.trim, shade: 1.6, outline: 1.9) }
        // The picture on the cloth. Not mirrored, so a moon stays a moon.
        let cream = Color(hex: 0xFBE7C4)
        let bx: CGFloat = look.hatShape == .bentLeft ? 46 : 53
        var ctx = ctx; ctx.translateBy(x: 0, y: 1)
        switch look.badge {
        case .moon: ctx.fill(moon(bx, 27, 5.2), with: .color(cream)); ctx.fill(dot(bx + 6.6, 22.4, 1.2), with: .color(cream)); ctx.fill(dot(bx + 6.8, 32, 1.2), with: .color(cream))
        case .star: ctx.fill(sparkle(bx, 26.5, 5.8), with: .color(cream)); ctx.fill(dot(bx - 5.4, 33.4, 1.2), with: .color(cream)); ctx.fill(dot(bx + 6, 32.4, 1.2), with: .color(cream))
        case .dots: for (x, y, r) in [(-5, 32, 1.9), (3, 25.6, 1.9), (0.4, 17.4, 1.5), (7.4, 33, 1.9)] as [(CGFloat, CGFloat, CGFloat)] { ctx.fill(dot(bx + x, y, r), with: .color(cream)) }
        case .patch:
            var q = ctx; q.translateBy(x: bx + 1, y: 28); q.rotate(by: .degrees(-10))
            let sq = Path(roundedRect: CGRect(x: -4.6, y: -4.6, width: 9.2, height: 9.2), cornerRadius: 1.6)
            q.fill(sq, with: .color(look.robe.base)); q.stroke(sq, with: .color(cream), style: StrokeStyle(lineWidth: 1.3, lineCap: .round, dash: [2, 2.1]))
        case .leaf:
            let l = Path { p in p.move(to: pt(bx - 4, 33)); p.addCurve(to: pt(bx + 5, 21), control1: pt(bx - 6, 25), control2: pt(bx - 1, 21)); p.addCurve(to: pt(bx - 4, 33), control1: pt(bx + 6, 29), control2: pt(bx + 2, 33)); p.closeSubpath() }
            ctx.fill(l, with: .color(cream)); ctx.line(curve(pt(bx - 5, 35), pt(bx - 2, 29), pt(bx + 2.6, 24.4)), look.hat.dark, 1.1)
        }
    }

    private enum Tone2 { static func brim(_ t: Tone) -> Tone { var b = t; b.base = t.dark; return b } }
}

// MARK: - Clans: the dragon they beat

/// A dragon that lost: crossed eyes, tongue out, dizzy stars. Same eye spot in all ten pictures.
struct BeatenDragon: View {
    var stage: Int
    var width: CGFloat
    var hue: Double = 0
    var stars = true
    var body: some View {
        dragonImage(stage).resizable().frame(width: width, height: width * 600 / 660)
            .saturation(0.82).hueRotation(.degrees(hue))
            .overlay {
                Canvas { c, s in
                    let k = s.width / 440, dark = Color(hex: 0x2A2140)
                    if (max(stage, 1) - 1) % 10 >= 7 { c.translateBy(x: 15.3 * k, y: 28.1 * k); c.scaleBy(x: 0.93, y: 0.93) }   // these three are drawn a little smaller, to fit their horns
                    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * k, y: y * k) }
                    // Tongue, hanging out of the corner of the mouth
                    let tongue = Path { q in
                        q.move(to: p(224, 209)); q.addCurve(to: p(236, 249), control1: p(224, 226), control2: p(222, 247))
                        q.addCurve(to: p(249, 206), control1: p(254, 251), control2: p(253, 222)); q.closeSubpath()
                    }
                    c.fill(tongue, with: .color(Color(hex: 0xF08A9B))); c.stroke(tongue, with: .color(dark), style: StrokeStyle(lineWidth: 4.5 * k, lineJoin: .round))
                    c.stroke(Path { q in q.move(to: p(237, 214)); q.addLine(to: p(238, 234)) }, with: .color(Color(hex: 0xB9475F)), style: StrokeStyle(lineWidth: 3.5 * k, lineCap: .round))
                    // Crossed-out eyes
                    for x: CGFloat in [183, 253] {
                        let eye = Path(ellipseIn: CGRect(x: (x - 29) * k, y: 112 * k, width: 58 * k, height: 58 * k))
                        c.fill(eye, with: .color(Color(hex: 0xFFF3DA))); c.stroke(eye, with: .color(dark), lineWidth: 4.5 * k)
                        let r: CGFloat = 13
                        c.stroke(Path { q in q.move(to: p(x - r, 141 - r)); q.addLine(to: p(x + r, 141 + r)); q.move(to: p(x + r, 141 - r)); q.addLine(to: p(x - r, 141 + r)) },
                                 with: .color(dark), style: StrokeStyle(lineWidth: 10 * k, lineCap: .round))
                    }
                }
            }
            .overlay(alignment: .top) { if stars { DizzyStars().frame(width: width * 0.62, height: width * 0.2).offset(x: -width * 0.005, y: -width * 0.045) } }
            .accessibilityElement(children: .ignore).accessibilityLabel("A beaten dragon").accessibilityAddTraits(.isImage)
    }
}

/// Stars on a ring above the head.
struct DizzyStars: View {
    var body: some View {
        Canvas { c, s in
            let ring = CGRect(x: s.width * 0.1, y: s.height * 0.3, width: s.width * 0.8, height: s.height * 0.42)
            c.stroke(Path(ellipseIn: ring), with: .color(Color(hex: 0xE0A52E, alpha: 0.75)), style: StrokeStyle(lineWidth: s.height * 0.045, dash: [s.height * 0.12, s.height * 0.09]))
            for (a, r) in [(200.0, 0.26), (340, 0.22), (85, 0.3)] {
                let q = CGPoint(x: ring.midX + cos(a * .pi / 180) * ring.width / 2, y: ring.midY + sin(a * .pi / 180) * ring.height / 2), R = s.height * r
                let star = Path { p in
                    for i in 0..<10 {
                        let an = Double(i) * .pi / 5 - .pi / 2, d = i % 2 == 0 ? R : R * 0.48, v = CGPoint(x: q.x + cos(an) * d, y: q.y + sin(an) * d)
                        if i == 0 { p.move(to: v) } else { p.addLine(to: v) }
                    }
                    p.closeSubpath()
                }
                c.fill(star, with: .color(Color(hex: 0xFFD25E))); c.stroke(star, with: .color(Color(hex: 0x2A2140)), style: StrokeStyle(lineWidth: s.height * 0.045, lineJoin: .round))
            }
        }
        .accessibilityHidden(true)
    }
}

private struct ClanTrophy: View {
    var name: String
    var size: CGFloat
    var body: some View {
        var d = NameDice(name, salt: 611)
        let back = d.pick([[0xFFF1CF, 0xEBBE6A], [0xE3E9FF, 0x93A7EA], [0xDDF3E0, 0x8CC49B], [0xF0E4FC, 0xB79BDF], [0xFFE3DA, 0xEB9C83], [0xD9F1F3, 0x83C1C8]] as [[UInt32]]).map { Color(hex: $0) }
        let stage = d.pick([1, 4, 5, 6, 8, 10]), hue = d.pick([0, 0, 215, 95, 265, 165, 35] as [Double]), lean = d.pick([-16, 16] as [Double])
        ZStack {
            Circle().fill(LinearGradient(colors: back, startPoint: .top, endPoint: .bottom))
                .shadow(color: Color(hex: 0x5A3A1C, alpha: 0.28), radius: size * 0.06, y: size * 0.05)
            BeatenDragon(stage: stage, width: size * 1.36, hue: hue, stars: false).rotationEffect(.degrees(lean)).offset(x: size * lean * 0.0035, y: size * 0.2)
                .frame(width: size * 0.92, height: size * 0.92).clipShape(Circle())
            Circle().strokeBorder(LinearGradient(colors: [.white, .white.opacity(0.25)], startPoint: .top, endPoint: .bottom), lineWidth: size * 0.04)
            DizzyStars().frame(width: size * 0.8, height: size * 0.3).rotationEffect(.degrees(lean * 0.6)).offset(y: -size * 0.4)
        }
        .padding(size * 0.04)
    }
}
