import SwiftUI

// Everything drawn in code: scenery, ink blots, the seal, day marks. Same line weight as the characters.

/// Paper-cut landscape: every layer casts a shadow on the one behind it.
struct BookScene: View {
    var theme: ArenaTheme
    /// The gate always happens at night.
    var gate = false
    /// Behind the fighters: the big dragon stands right of center, so the scenery makes room for it.
    var open = false

    private struct Tones { var sky, sun, far, near, cap, ground, line: Color }
    private var t: Tones {
        if gate { return Tones(sky: BookInk.nightRaised, sun: Color(hex: 0xF3DFB4), far: Color(hex: 0x3B3470), near: Color(hex: 0x4A4386), cap: Color(hex: 0x5A5299), ground: Color(hex: 0x3B3470), line: BookInk.cream.opacity(0.0)) }
        switch theme {
        case .volcano: return Tones(sky: Color(hex: 0xF8DC9C), sun: Color(hex: 0xFFF8E6), far: Color(hex: 0xEFC582), near: Color(hex: 0xE2A95C), cap: Color(hex: 0xFBF5E6), ground: Color(hex: 0xC58A45), line: .ink)
        case .frost: return Tones(sky: Color(hex: 0xCADFE4), sun: Color(hex: 0xFBF5E6), far: Color(hex: 0xAFC0BC), near: Color(hex: 0x8FA6A4), cap: Color(hex: 0xFBF9F2), ground: Color(hex: 0xF1EEE3), line: .ink)
        case .forest: return Tones(sky: Color(hex: 0xDFEBC2), sun: Color(hex: 0xFBF5E6), far: Color(hex: 0xBBC48A), near: Color(hex: 0x9CAE6E), cap: Color(hex: 0xFBF5E6), ground: Color(hex: 0x7D9657), line: .ink)
        case .night: return Tones(sky: Color(hex: 0xB9AFE6), sun: Color(hex: 0xFFF3D0), far: Color(hex: 0xA093D6), near: Color(hex: 0x8A7CC6), cap: Color(hex: 0xEDE7FB), ground: Color(hex: 0x7568B4), line: .ink)
        }
    }

    static func sky(_ theme: ArenaTheme) -> Color { BookScene(theme: theme).t.sky }

    var body: some View {
        let t = t, stars = gate || theme == .night
        Canvas { ctx, size in
            let w = size.width, h = size.height, horizon = h * 0.74
            func draw(_ p: Path, _ c: Color) {
                var lifted = ctx
                lifted.addFilter(.shadow(color: Color(hex: 0x2A1608, alpha: gate ? 0.35 : 0.26), radius: h * 0.028, x: 0, y: h * 0.008))
                lifted.fill(p, with: .color(c))
                let b = p.boundingRect
                ctx.fill(p, with: .linearGradient(Gradient(colors: [.white.opacity(gate ? 0.16 : 0.42), .white.opacity(0), .black.opacity(0.1)]), startPoint: CGPoint(x: b.midX, y: b.minY), endPoint: CGPoint(x: b.midX, y: min(b.maxY, h))))
            }
            func line(_ a: CGPoint, _ b: CGPoint, _ width: CGFloat = BookPage.line) {
                ctx.stroke(Path { $0.move(to: a); $0.addLine(to: b) }, with: .color(gate ? BookInk.cream.opacity(0.18) : t.line.opacity(0.16)), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(t.sky))

            // Sun or moon, and stars
            let r = h * (open ? 0.062 : 0.105), c = open ? CGPoint(x: w * 0.87, y: h * 0.13) : CGPoint(x: w * (stars ? 0.19 : 0.2), y: h * 0.2)
            if stars {
                draw(BookMoon().path(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), t.sun)
                for (x, y, s) in [(0.42, 0.1, 9.0), (0.08, 0.42, 6), (0.36, 0.34, 5), (0.56, 0.06, 5), (0.93, 0.1, 8), (0.3, 0.07, 4), (0.95, 0.4, 5)] {
                    ctx.fill(FourStar().path(in: CGRect(x: w * x - s / 2, y: h * y - s / 2, width: s, height: s)), with: .color(t.sun))
                }
            } else {
                draw(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), t.sun)
            }

            func peak(_ x: CGFloat, _ width: CGFloat, _ height: CGFloat, _ fill: Color, cap: Bool) {
                let top = CGPoint(x: w * x, y: horizon - h * height), half = w * width / 2, base = horizon + h * 0.08
                draw(Path { p in p.move(to: CGPoint(x: top.x - half, y: base)); p.addLine(to: top); p.addLine(to: CGPoint(x: top.x + half, y: base)); p.closeSubpath() }, fill)
                guard cap else { return }
                let k: CGFloat = 0.27, y = top.y + (base - top.y) * k
                draw(Path { p in
                    p.move(to: top); p.addLine(to: CGPoint(x: top.x + half * k, y: y))
                    p.addLine(to: CGPoint(x: top.x + half * k * 0.35, y: y - h * 0.035)); p.addLine(to: CGPoint(x: top.x, y: y + h * 0.015))
                    p.addLine(to: CGPoint(x: top.x - half * k * 0.4, y: y - h * 0.03)); p.addLine(to: CGPoint(x: top.x - half * k, y: y)); p.closeSubpath()
                }, t.cap)
            }
            func tree(_ x: CGFloat, _ base: CGFloat, _ s: CGFloat) {
                draw(Path(CGRect(x: x - s * 0.06, y: base - s * 0.2, width: s * 0.12, height: s * 0.2)), theme == .frost ? t.near : Color(hex: 0x6B4A2E))
                for (i, k) in [CGFloat(0.55), 0.42, 0.28].enumerated() {
                    let y = base - s * 0.16 - CGFloat(i) * s * 0.24
                    draw(Path { p in p.move(to: CGPoint(x: x - s * k * 0.62, y: y)); p.addLine(to: CGPoint(x: x, y: y - s * 0.42)); p.addLine(to: CGPoint(x: x + s * k * 0.62, y: y)); p.closeSubpath() },
                         theme == .frost ? (i == 2 ? t.cap : Color(hex: 0x5F7F78)) : Color(hex: 0x4F6F45))
                }
            }

            switch (gate, theme) {
            case (false, .volcano):
                peak(0.93, 0.62, 0.34, t.far, cap: false)
                peak(0.08, 0.5, 0.26, t.far, cap: false)
                // The volcano: open crater, three puffs of smoke, a run of light
                let x = w * (open ? 0.17 : 0.42), top = horizon - h * (open ? 0.3 : 0.42), base = horizon + h * 0.08, half = w * 0.33, lip = w * 0.055
                draw(Path { p in p.move(to: CGPoint(x: x - half, y: base)); p.addQuadCurve(to: CGPoint(x: x - lip, y: top), control: CGPoint(x: x - half * 0.32, y: base - h * 0.12))
                    p.addLine(to: CGPoint(x: x + lip, y: top)); p.addQuadCurve(to: CGPoint(x: x + half, y: base), control: CGPoint(x: x + half * 0.32, y: base - h * 0.12)); p.closeSubpath() }, t.near)
                for (dx, dy, s) in open ? [(0.0, 0.04, 0.03), (0.03, 0.09, 0.04), (0.0, 0.15, 0.028)] : [(0.0, 0.06, 0.055), (0.035, 0.145, 0.07), (-0.01, 0.245, 0.05)] {
                    draw(Path(ellipseIn: CGRect(x: x + w * dx - h * s, y: top - h * dy - h * s, width: h * s * 2, height: h * s * 1.7)), t.cap)
                }
                draw(Path(ellipseIn: CGRect(x: x - lip, y: top - h * 0.018, width: lip * 2, height: h * 0.036)), Color(hex: 0xE0A52E))
                draw(Path { p in p.move(to: CGPoint(x: x - lip * 0.5, y: top + h * 0.012)); p.addLine(to: CGPoint(x: x - lip * 0.7, y: top + h * 0.13)); p.addLine(to: CGPoint(x: x - lip * 0.15, y: top + h * 0.08))
                    p.addLine(to: CGPoint(x: x + lip * 0.25, y: top + h * 0.19)); p.addLine(to: CGPoint(x: x + lip * 0.6, y: top + h * 0.012)); p.closeSubpath() }, Color(hex: 0xE0A52E))
            case (false, .forest):
                draw(Path(ellipseIn: CGRect(x: -w * 0.25, y: horizon - h * 0.2, width: w * 0.9, height: h * 0.6)), t.far)
                draw(Path(ellipseIn: CGRect(x: w * 0.35, y: horizon - h * 0.28, width: w * 0.95, height: h * 0.7)), t.near)
                tree(w * 0.1, horizon + h * 0.03, h * 0.3); tree(w * 0.42, horizon - h * 0.05, h * 0.26); tree(w * 0.53, horizon + h * 0.02, h * 0.36)
            default:
                peak(0.72, 0.8, 0.5, t.far, cap: !gate); peak(0.12, 0.62, 0.3, t.far, cap: false); peak(0.4, 0.56, 0.4, t.near, cap: !gate)
                if theme == .frost && !gate { tree(w * 0.07, horizon + h * 0.03, h * 0.26); tree(w * 0.56, horizon + h * 0.02, h * 0.3) }
            }

            // Ground with a few pen strokes
            draw(Path { p in p.move(to: CGPoint(x: -4, y: horizon + h * 0.025)); p.addQuadCurve(to: CGPoint(x: w + 4, y: horizon + h * 0.01), control: CGPoint(x: w * 0.5, y: horizon - h * 0.05))
                p.addLine(to: CGPoint(x: w + 4, y: h + 4)); p.addLine(to: CGPoint(x: -4, y: h + 4)); p.closeSubpath() }, t.ground)
            for (x, y, l) in [(0.04, 0.84, 0.07), (0.3, 0.8, 0.1), (0.36, 0.93, 0.13), (0.62, 0.95, 0.2), (0.88, 0.86, 0.08), (0.45, 0.86, 0.05)] {
                line(CGPoint(x: w * x, y: h * y), CGPoint(x: w * (x + l), y: h * y))
            }
        }
        .accessibilityHidden(true)
    }
}

/// The dragon, breathing for half a minute, then still (saves battery). Its size is the drawn dragon, not the empty border around it in the file.
struct BookDragon: View {
    var stage: Int
    var width: CGFloat
    var breathes = true
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var inhale = false

    /// Drawn part of the 1320 x 1200 files.
    static func outline(_ stage: Int) -> CGRect {
        switch (max(stage, 1) - 1) % 10 + 1 {
        case 1...3: return CGRect(x: 155, y: 101, width: 1050, height: 1066)
        case 4...7: return CGRect(x: 65, y: 35, width: 1190, height: 1132)
        case 8, 9: return CGRect(x: 52, y: 19, width: 1216, height: 1151)
        default: return CGRect(x: 46, y: 45, width: 1228, height: 1125)
        }
    }
    /// Widest size that fits both limits.
    static func fit(_ stage: Int, width: CGFloat, height: CGFloat) -> CGFloat {
        let o = outline(stage); return max(1, min(width, height * o.width / o.height))
    }

    var body: some View {
        let o = Self.outline(stage), k = width / o.width
        Color.clear.frame(width: width, height: o.height * k)
            .overlay(alignment: .topLeading) {
                dragonImage(stage).resizable().frame(width: 1320 * k, height: 1200 * k).offset(x: -o.minX * k, y: -o.minY * k)
            }
            .background(alignment: .bottom) {
                Ellipse().fill(RadialGradient(colors: [Color(hex: 0x2A1608, alpha: 0.42), .clear], center: .center, startRadius: 0, endRadius: width * 0.4))
                    .frame(width: width * 0.8, height: width * 0.8).scaleEffect(y: 0.14, anchor: .bottom).offset(y: width * 0.035)
            }
            .shadow(color: Color(hex: 0x2A1608, alpha: 0.24), radius: width * 0.035, y: width * 0.03)
            .scaleEffect(x: inhale ? 1.006 : 1, y: inhale ? 0.984 : 1, anchor: .bottom)
            .onAppear {
                guard breathes && !still else { return }
                withAnimation(.easeInOut(duration: 1.9).repeatCount(15, autoreverses: true)) { inhale = true }
            }
            .accessibilityElement(children: .ignore).accessibilityAddTraits(.isImage)
            .accessibilityLabel(GameRules.dragon(stage).name)
    }
}

/// A dragon nobody has met yet: one flat shape.
struct BookSilhouette: View {
    var stage: Int
    var body: some View {
        dragonImage(stage).renderingMode(.template).resizable().scaledToFit().foregroundStyle(Color.ink.opacity(0.28))
            .accessibilityLabel("Dragon not met yet")
    }
}

/// Dragon and wizard, standing in the scene behind them.
struct BookFighters: View {
    var stage: Int
    var height: CGFloat
    var struck = false
    /// False only for the first moment after launch: the dragon drops in, the wizard steps up.
    var landed = true
    /// Goes up by one for every landing or poke.
    var squash = 0
    var poke: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        GeometryReader { g in
            BookDragon(stage: stage, width: BookDragon.fit(stage, width: g.size.width * 0.86, height: height))
                .rotationEffect(.degrees(struck ? 5 : 0), anchor: .bottom)
                .scaleEffect(x: landed ? 1 : 0.94, y: landed ? 1 : 1.06, anchor: .bottom).offset(y: landed ? 0 : -height * 1.5)
                .keyframeAnimator(initialValue: 1.0, trigger: squash) { v, y in v.scaleEffect(x: 2 - y, y: y, anchor: .bottom) } keyframes: { _ in
                    // Squash, stretch, settle
                    KeyframeTrack { CubicKeyframe(still ? 1 : 0.9, duration: 0.09); CubicKeyframe(still ? 1 : 1.04, duration: 0.14); SpringKeyframe(1, duration: 0.35) }
                }
                .contentShape(Rectangle()).onTapGesture(perform: poke)
                .accessibilityAddTraits(.isButton).accessibilityHint("Pokes the dragon")
                .offset(x: 14).frame(width: g.size.width, height: height, alignment: .bottomTrailing)
            wizardImage().resizable().scaledToFit().frame(height: height * 0.47)
                .shadow(color: Color(hex: 0x2A1608, alpha: 0.28), radius: 7, y: 6)
                .offset(x: landed ? -4 : -150, y: 4).frame(width: g.size.width, height: height, alignment: .bottomLeading)
                .accessibilityLabel("Your wizard")
        }
        .frame(height: height)
    }
}
extension View {
    /// Rounded picture with a bright rim that floats on the page.
    func bookWindow(_ height: CGFloat, radius: CGFloat = 30, night: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return frame(height: height).clipShape(shape)
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(night ? 0.5 : 1), .white.opacity(night ? 0.08 : 0.45)], startPoint: .top, endPoint: .bottom), lineWidth: night ? 1.5 : 3))
            .background(shape.fill(Color.panel).shadow(color: Color(hex: 0x2A1608, alpha: night ? 0.5 : 0.24), radius: 22, y: 14))
    }
}

/// The gate: a small window on the night, and a dragon that no longer fits in it.
struct BookGatePicture: View {
    var stage: Int
    var out: Bool
    var body: some View {
        GeometryReader { g in
            let w = BookDragon.fit(stage, width: g.size.width + 10, height: g.size.height * 0.97)
            let o = BookDragon.outline(stage), h = w * o.height / o.width
            ZStack {
                BookScene(theme: .night, gate: true).frame(width: w * 0.8).bookWindow(h * 0.84, radius: 36, night: true)
                BookDragon(stage: stage, width: w).scaleEffect(out ? 1 : 0.62, anchor: .bottom).offset(y: out ? 0 : -h * 0.12)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
    }
}

// MARK: - Ink

/// A blot with drops around it.
struct BookBlot: Shape {
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY), R = min(r.width, r.height) / 2
        let radii: [CGFloat] = [0.8, 0.7, 0.88, 0.72, 0.8, 0.7, 0.86, 0.72, 0.84, 0.7, 0.8, 0.69, 0.88, 0.73]
        func pt(_ i: Int, _ k: CGFloat = 1) -> CGPoint {
            let a = Double(i) / Double(radii.count) * 2 * .pi - 0.4
            return CGPoint(x: c.x + cos(a) * R * radii[i % radii.count] * k * (r.width / (2 * R)), y: c.y + sin(a) * R * radii[i % radii.count] * k)
        }
        func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        var p = Path()
        p.move(to: mid(pt(radii.count - 1), pt(0)))
        for i in 0..<radii.count { p.addQuadCurve(to: mid(pt(i), pt((i + 1) % radii.count)), control: pt(i, 1.12)) }
        p.closeSubpath()
        for (i, k, s) in [(2, 1.16, 0.07), (8, 1.1, 0.085), (6, 1.24, 0.045), (12, 1.17, 0.055), (0, 1.36, 0.035)] as [(Int, CGFloat, CGFloat)] {
            let q = pt(i, k); p.addEllipse(in: CGRect(x: q.x - R * s, y: q.y - R * s, width: R * s * 2, height: R * s * 2))
        }
        return p
    }
}

/// The number that lands on the picture. Ink = your hit, red = the dragon healed.
struct BookHit: Equatable { var amount: Int; var heal: Bool; var id = UUID() }
struct BookHitBlot: View {
    var hit: BookHit
    var ink = BookInk.night
    var body: some View {
        ZStack {
            BookBlot().fill(LinearGradient(colors: [hit.heal ? Color(hex: 0xDE5A3C) : Color.brandTop, hit.heal ? Color.fire : ink], startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 6)
            Text(hit.heal ? "+\(hit.amount) HP" : "−\(hit.amount)").font(.bookSerif(BookSize.title)).foregroundStyle(BookInk.cream)
                .lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 34)
        }
        .frame(width: 164, height: 138)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hit.heal ? "The dragon healed \(hit.amount)" : "Hit for \(hit.amount)")
    }
}

/// Short sideways shake.
struct BookShake: GeometryEffect {
    var t: CGFloat
    var animatableData: CGFloat { get { t } set { t = newValue } }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: sin(t * .pi * 6) * 8 * (1 - t.truncatingRemainder(dividingBy: 1)), y: 0))
    }
}

/// A page burnt from the top: soft uneven bites.
struct BookBurntEdge: Shape {
    func path(in r: CGRect) -> Path {
        let deep: [CGFloat] = [0.62, 0.8, 0.66, 0.9, 0.72, 0.5, 0.58, 0.42, 0.6, 0.98, 0.84, 0.7, 0.88, 0.6, 0.74]
        let pts = deep.enumerated().map { CGPoint(x: r.width * CGFloat($0.offset) / CGFloat(deep.count - 1), y: r.height * $0.element) }
        return Path { p in
            p.move(to: .zero); p.addLine(to: pts[0])
            for i in 1..<pts.count {
                let a = pts[i - 1], b = pts[i]
                p.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2, y: max(a.y, b.y) + r.height * 0.1))
            }
            p.addLine(to: CGPoint(x: r.maxX, y: 0)); p.closeSubpath()
        }
    }
}

struct BookMoon: Shape {
    func path(in r: CGRect) -> Path {
        Path(ellipseIn: r).subtracting(Path(ellipseIn: r.offsetBy(dx: r.width * 0.34, dy: -r.height * 0.14)))
    }
}

// MARK: - Seal and marks

struct BookSealEdge: Shape {
    func path(in r: CGRect) -> Path {
        let n = 16, c = CGPoint(x: r.midX, y: r.midY), R = r.width / 2
        var p = Path()
        for i in 0...n * 8 {
            let a = Double(i) / Double(n * 8) * 2 * .pi, k = R * (0.955 + 0.045 * cos(a * Double(n)))
            let q = CGPoint(x: c.x + cos(a) * k, y: c.y + sin(a) * k)
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath(); return p
    }
}

/// The all-day seal. Whole = holding, split = on a break, dashed = not cast yet.
struct BookSeal: View {
    enum Phase { case none, holding, open }
    var phase: Phase
    var size: CGFloat = 92
    var body: some View {
        ZStack {
            switch phase {
            case .none:
                BookSealEdge().stroke(Color.muted, style: StrokeStyle(lineWidth: BookPage.line, dash: [5, 4]))
                FourStar().stroke(Color.muted, lineWidth: BookPage.line).frame(width: size * 0.34, height: size * 0.34)
            case .holding: face
            case .open:
                face.mask { Rectangle().padding(.trailing, size / 2).padding([.vertical, .leading], -size * 0.3) }.rotationEffect(.degrees(-6), anchor: .bottom).offset(x: -2)
                face.mask { Rectangle().padding(.leading, size / 2).padding([.vertical, .trailing], -size * 0.3) }.rotationEffect(.degrees(6), anchor: .bottom).offset(x: 2)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
    private var face: some View {
        ZStack {
            // Pressed wax: lit from the top left, with a sunken ring
            BookSealEdge().fill(RadialGradient(colors: [Color(hex: 0x7C95F2), Color.brand, Color.brandEdge], center: UnitPoint(x: 0.3, y: 0.22), startRadius: 0, endRadius: size * 0.82))
                .shadow(color: Color.brandEdge.opacity(0.42), radius: size * 0.09, y: size * 0.06)
            Circle().fill(Color.brand.shadow(.inner(color: .black.opacity(0.42), radius: size * 0.035, y: size * 0.025))).padding(size * 0.13)
            Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.1), .white.opacity(0.55)], startPoint: .top, endPoint: .bottom), lineWidth: 1).padding(size * 0.13)
            FourStar().fill(LinearGradient(colors: [.white, Color(hex: 0xE9DCC0)], startPoint: .top, endPoint: .bottom)).frame(width: size * 0.42, height: size * 0.42)
                .shadow(color: .black.opacity(0.35), radius: 2, y: 2)
        }
    }
}

/// One day: gold star = clean, dot = kept with breaks, moon = a spell broke, empty = nothing yet.
struct BookDayMark: View {
    var status: Int?
    var size: CGFloat = 34
    var body: some View {
        ZStack {
            if status == nil { Circle().stroke(Color.ink.opacity(0.35), style: StrokeStyle(lineWidth: BookPage.line, dash: [3, 3])) }
            else {
                Circle().fill(status == 2 ? Color.goldLeaf : status == 1 ? .white : Color(hex: 0xDED6E4)).lit(Circle(), status == 2 ? 1 : 0.5)
                    .shadow(color: status == 2 ? Color(hex: 0x9A6A10, alpha: 0.45) : Color.cardShadow, radius: size * 0.12, y: size * 0.08)
            }
            switch status {
            case 2: FourStar().fill(Color.ink).frame(width: size * 0.52, height: size * 0.52)
            case 1: Circle().fill(Color.ink).frame(width: size * 0.26, height: size * 0.26)
            case 0: BookMoon().fill(Color.ink).frame(width: size * 0.4, height: size * 0.4)
            default: EmptyView()
            }
        }
        .frame(width: size, height: size)
    }
}
struct BookWeek: View {
    var history: [String: DayLog]
    var today: Int?
    var body: some View {
        let cal = Calendar.current, start = cal.startOfDay(for: .now)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 0) {
                ForEach((0..<7).reversed(), id: \.self) { back in
                    let d = cal.date(byAdding: .day, value: -back, to: start)!, now = back == 0
                    let st = now ? today : history[GameRules.dayKey(d)]?.status
                    VStack(spacing: 7) {
                        BookDayMark(status: st).padding(4).overlay { if now { Circle().stroke(Color.you, lineWidth: 2) } }
                        Text(now ? "Today" : d.formatted(.dateTime.weekday(.abbreviated)))
                            .font(.bookSans(BookSize.caption, now ? .bold : .regular)).foregroundStyle(now ? Color.you : Color.muted)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(now ? "Today" : d.formatted(.dateTime.weekday(.wide))): \(word(st))")
                }
            }
            HStack(spacing: 14) { key(2, "clean"); key(1, "kept, with breaks"); key(0, "missed") }.accessibilityHidden(true)
        }
    }
    private func word(_ s: Int?) -> String { s == 2 ? "clean day" : s == 1 ? "kept, with breaks" : s == 0 ? "missed" : "no entry" }
    private func key(_ s: Int, _ t: String) -> some View {
        HStack(spacing: 6) { BookDayMark(status: s, size: 14); Text(t).font(.bookSans(BookSize.caption)).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.7) }
    }
}
