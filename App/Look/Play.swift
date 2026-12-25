import SwiftUI

// The playful parts: small dragons that peek, paper notes, a dial, stamps and a card a character climbs out of.

// MARK: - Critter

/// A little dragon that peeks over the bottom edge of whatever holds it. Drawn in a 100-point square.
struct Critter: View {
    enum Kind { case round, flame, wide, tall }
    enum Mood { case awake, sleepy, wink, greedy, happy }
    var shape: Kind = .round
    var mood: Mood = .awake
    var color: Color = .brandTop
    var dark: Color = .brandEdge
    var size: CGFloat = 72

    var body: some View {
        Canvas { ctx, sz in
            ctx.scaleBy(x: sz.width / 100, y: sz.width / 100)
            let ink = StrokeStyle(lineWidth: 3.6, lineCap: .round, lineJoin: .round)
            let top: CGFloat = [.round: 30, .flame: 24, .wide: 32, .tall: 20][shape]!
            let half: CGFloat = [.round: 35, .flame: 34, .wide: 43, .tall: 28][shape]!
            // Horns
            for side in [-1.0, 1.0] {
                let x = 50 + side * half * 0.62, y = top + (shape == .flame ? 22 : 7)
                let horn = Path { p in
                    p.move(to: CGPoint(x: x - 7, y: y + 4))
                    p.addQuadCurve(to: CGPoint(x: x + side * 9, y: y - 20), control: CGPoint(x: x - 5 + side * 2, y: y - 12))
                    p.addQuadCurve(to: CGPoint(x: x + 7, y: y + 4), control: CGPoint(x: x + 8 + side * 2, y: y - 8))
                }
                ctx.fill(horn, with: .color(Color(hex: 0xFFF0D2))); ctx.stroke(horn, with: .color(dark), style: ink)
            }
            // Body
            let body = Path { p in
                if shape == .flame {
                    p.move(to: CGPoint(x: 14, y: 116))
                    p.addCurve(to: CGPoint(x: 52, y: 12), control1: CGPoint(x: 10, y: 58), control2: CGPoint(x: 42, y: 46))
                    p.addCurve(to: CGPoint(x: 86, y: 116), control1: CGPoint(x: 62, y: 44), control2: CGPoint(x: 92, y: 58))
                    p.closeSubpath()
                } else {
                    p.addRoundedRect(in: CGRect(x: 50 - half, y: top, width: half * 2, height: 100), cornerSize: CGSize(width: min(half, 34), height: min(half, 34)), style: .continuous)
                }
            }
            ctx.fill(body, with: .color(color)); ctx.stroke(body, with: .color(dark), style: ink)
            ctx.drawLayer { c in
                c.clip(to: body)
                c.fill(Path(ellipseIn: CGRect(x: 50 - half * 0.9, y: top - 8, width: half * 1.1, height: 26)), with: .color(.white.opacity(0.2)))
            }
            // Face
            let ey = top + (shape == .flame ? 40 : 29), gap: CGFloat = 14
            for side in [-1.0, 1.0] {
                let x = 50 + side * gap
                let closed = mood == .happy || (mood == .wink && side > 0)
                if closed {
                    ctx.stroke(Path { p in p.move(to: CGPoint(x: x - 8, y: ey + 2)); p.addQuadCurve(to: CGPoint(x: x + 8, y: ey + 2), control: CGPoint(x: x, y: ey - 9)) }, with: .color(dark), style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
                    continue
                }
                let r: CGFloat = mood == .greedy ? 12.5 : 11
                let eye = Path(ellipseIn: CGRect(x: x - r, y: ey - r, width: r * 2, height: r * 2))
                ctx.fill(eye, with: .color(.white))
                let look: CGFloat = mood == .greedy ? 0 : -2
                ctx.fill(Path(ellipseIn: CGRect(x: x - 6 + look, y: ey - 5, width: 12, height: 12)), with: .color(.ink))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 4 + look, y: ey - 4, width: 4.6, height: 4.6)), with: .color(.white))
                if mood == .sleepy { ctx.drawLayer { c in c.clip(to: eye); c.fill(Path(CGRect(x: x - r, y: ey - r, width: r * 2, height: r * 1.05)), with: .color(color)); c.fill(Path(CGRect(x: x - r, y: ey - 1, width: r * 2, height: 3)), with: .color(dark)) } }
                ctx.stroke(eye, with: .color(dark), style: StrokeStyle(lineWidth: 3))
            }
            let my = ey + 17
            let mouth = Path { p in
                if mood == .greedy {
                    p.move(to: CGPoint(x: 38, y: my)); p.addLine(to: CGPoint(x: 62, y: my)); p.addQuadCurve(to: CGPoint(x: 38, y: my), control: CGPoint(x: 50, y: my + 20)); p.closeSubpath()
                } else { p.move(to: CGPoint(x: 43, y: my)); p.addQuadCurve(to: CGPoint(x: 57, y: my), control: CGPoint(x: 50, y: my + (mood == .sleepy ? 2 : 7))) }
            }
            if mood == .greedy { ctx.fill(mouth, with: .color(dark)) }
            ctx.stroke(mouth, with: .color(dark), style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
            if mood == .greedy { ctx.fill(Path { p in p.move(to: CGPoint(x: 42, y: my)); p.addLine(to: CGPoint(x: 45.5, y: my + 6)); p.addLine(to: CGPoint(x: 49, y: my)) }, with: .color(.white)) }
        }
        .frame(width: size, height: size * 0.9)
        .accessibilityHidden(true)
    }

    static let red = (Color(hex: 0xE8704F), Color(hex: 0x8E2413)), blue = (Color(hex: 0x7E95EE), Color(hex: 0x1D3187))
    static let green = (Color(hex: 0x6DB28A), Color(hex: 0x1F5A38)), gold = (Color(hex: 0xF0BF55), Color(hex: 0x7F5A0E)), plum = (Color(hex: 0x9C86D8), Color(hex: 0x3A2A70))
    init(_ shape: Kind, _ mood: Mood, _ c: (Color, Color), size: CGFloat = 72) { self.shape = shape; self.mood = mood; color = c.0; dark = c.1; self.size = size }
}

/// A row with a critter peeking over its bottom edge.
struct PeekRow: View {
    var title: String
    var note: String
    var critter: Critter
    var night = false
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AppFont.title(ts(19), .bold)).foregroundStyle(night ? BookInk.cream : Color.ink)
                Text(note).font(AppFont.text(ts(14), .medium)).foregroundStyle(night ? BookInk.creamQuiet : Color.muted)
            }
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: critter.size + 6)
        }
        .padding(.leading, 20).padding(.vertical, 15).frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
        .overlay(alignment: .bottomTrailing) { critter.padding(.trailing, 18) }
        .clipShape(shape)
        .background {
            shape.fill(night ? AnyShapeStyle(Color.white.opacity(0.1)) : AnyShapeStyle(Color.white.opacity(0.92)))
                .overlay(shape.strokeBorder(.white.opacity(night ? 0.18 : 1), lineWidth: 1.5))
                .compositingGroup().shadow(color: .cardShadow.opacity(night ? 0 : 0.8), radius: 12, y: 6)
        }
        .contentShape(shape)
    }
}

// MARK: - Notes

/// A paper note with handwriting. The excuses we all make.
struct StickyNote: View {
    enum Fix { case pin, tape }
    var text: String
    var paper: Color
    var fix: Fix = .tape
    var tilt: Double
    var width: CGFloat = 118
    var body: some View {
        Text(text).font(AppFont.hand(21)).foregroundStyle(Color.ink.opacity(0.85)).multilineTextAlignment(.leading).lineSpacing(-2)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 13).padding(.top, 22).padding(.bottom, 16).frame(width: width, alignment: .leading)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 3, bottomTrailingRadius: 22, topTrailingRadius: 3)
                    .fill(LinearGradient(colors: [paper, paper.mix(.white, 0.35)], startPoint: .bottomTrailing, endPoint: .topLeading))
                    .shadow(color: Color(hex: 0x5A3A1C, alpha: 0.2), radius: 9, x: 2, y: 8)
            }
            .overlay(alignment: .top) {
                switch fix {
                case .pin:
                    Circle().fill(Color.fire).frame(width: 17, height: 17).lit(Circle(), 1.3).shadow(color: .black.opacity(0.35), radius: 3, x: 2, y: 5).offset(y: -5)
                case .tape:
                    Rectangle().fill(Color(hex: 0xF3E4C4, alpha: 0.85)).frame(width: 52, height: 17).rotationEffect(.degrees(-3)).shadow(color: .black.opacity(0.08), radius: 1, y: 1).offset(y: -8)
                }
            }
            .rotationEffect(.degrees(tilt))
    }
}

/// A hand-drawn loop that ends in an arrow pointing down.
struct CurlyArrow: Shape {
    var progress: Double = 1
    var animatableData: Double { get { progress } set { progress = newValue } }
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        let line = Path { a in
            a.move(to: p(0.98, 0.1))
            a.addCurve(to: p(0.12, 0.16), control1: p(0.7, 0.42), control2: p(0.16, 0.44))
            a.addCurve(to: p(0.46, 0.36), control1: p(0.08, -0.08), control2: p(0.42, 0.0))
            a.addCurve(to: p(0.5, 1), control1: p(0.5, 0.6), control2: p(0.44, 0.8))
        }
        var out = line.trimmedPath(from: 0, to: min(1, progress * 1.15))
        if progress > 0.87 {
            out.move(to: p(0.32, 0.86)); out.addLine(to: p(0.5, 1)); out.addLine(to: p(0.7, 0.85))
        }
        return out
    }
}

// MARK: - Dial

/// Hours a day on a clock-like ring. Drag around it, or tap anywhere on it.
struct HourDial: View {
    @Binding var hours: Double
    var size: CGFloat = 264
    @Environment(\.accessibilityReduceMotion) private var still
    private let maxHours = 12.0

    var body: some View {
        let ring = size * 0.8, thick = size * 0.13
        ZStack {
            ForEach(0..<48, id: \.self) { i in
                let big = i % 4 == 0
                Capsule().fill(Color.ink.opacity(big ? 0.75 : 0.18)).frame(width: big ? 2.6 : 1.6, height: big ? 11 : 6)
                    .offset(y: -size / 2 + 6).rotationEffect(.degrees(Double(i) * 7.5))
            }
            Circle().stroke(Color.white.opacity(0.6).shadow(.inner(color: .black.opacity(0.14), radius: 4, y: 2)), lineWidth: thick).frame(width: ring - thick, height: ring - thick)
            Circle().trim(from: 0, to: hours / maxHours).stroke(heat, style: StrokeStyle(lineWidth: thick, lineCap: .butt)).rotationEffect(.degrees(-90))
                .frame(width: ring - thick, height: ring - thick)
            // Handle: the dragon's own face rides the ring
            Circle().fill(.white).frame(width: thick + 16, height: thick + 16).shadow(color: .black.opacity(0.25), radius: 6, y: 4)
                .overlay { Critter(.round, hours >= 7 ? .greedy : hours <= 2 ? .sleepy : .awake, Critter.red, size: thick + 8).offset(y: 3).clipShape(Circle()) }
                .rotationEffect(.degrees(-hours / maxHours * 360)).offset(y: -(ring - thick) / 2).rotationEffect(.degrees(hours / maxHours * 360))
            VStack(spacing: -4) {
                Text("\(Int(hours))").font(AppFont.title(size * 0.26, .heavy)).foregroundStyle(Color.ink).contentTransition(still ? .identity : .numericText(value: hours))
                Text(hours == 1 ? "hour a day" : "hours a day").font(AppFont.text(14, .semibold)).foregroundStyle(Color.onSky)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { v in
            var turn = atan2(v.location.x - size / 2, size / 2 - v.location.y) / (2 * .pi)
            if turn < 0 { turn += 1 }
            let dragging = hypot(v.translation.width, v.translation.height) > 4
            var h = max(1, (turn * maxHours).rounded()); if h == 0 { h = maxHours }
            if dragging && abs(h - hours) > 6 { return }   // crossing the top must not jump from 12 to 1
            if h != hours { withAnimation(still ? nil : .snappy(duration: 0.2)) { hours = h } }
        })
        .sensoryFeedback(.selection, trigger: hours)
        .accessibilityElement(children: .ignore).accessibilityLabel("Hours a day on your phone").accessibilityValue("\(Int(hours))")
        .accessibilityAdjustableAction { d in hours = min(maxHours, max(1, hours + (d == .increment ? 1 : -1))) }
    }
    private var heat: Color { hours <= 2 ? Color(hex: 0x6DB28A) : hours <= 5 ? Color(hex: 0xF0BF55) : Color(hex: 0xE8704F) }
}

// MARK: - Stamps

/// Paper with a row of holes torn along every edge.
struct StampEdge: Shape {
    func path(in r: CGRect) -> Path {
        let want = max(6, r.width / 13)
        let nx = max(4, Int(r.width / want)), ny = max(4, Int(r.height / want)), dx = r.width / CGFloat(nx), dy = r.height / CGFloat(ny), hole = want * 0.3
        var p = Path(); p.move(to: CGPoint(x: r.minX, y: r.minY))
        for i in 0..<nx { p.addArc(center: CGPoint(x: r.minX + (CGFloat(i) + 0.5) * dx, y: r.minY), radius: hole, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true) }
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        for i in 0..<ny { p.addArc(center: CGPoint(x: r.maxX, y: r.minY + (CGFloat(i) + 0.5) * dy), radius: hole, startAngle: .degrees(270), endAngle: .degrees(90), clockwise: true) }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        for i in (0..<nx).reversed() { p.addArc(center: CGPoint(x: r.minX + (CGFloat(i) + 0.5) * dx, y: r.maxY), radius: hole, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true) }
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        for i in (0..<ny).reversed() { p.addArc(center: CGPoint(x: r.minX, y: r.minY + (CGFloat(i) + 0.5) * dy), radius: hole, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: true) }
        p.closeSubpath(); return p
    }
}

/// A beaten dragon, kept as a postage stamp.
struct DragonStamp: View {
    var stage: Int
    var caption: String
    var number: String
    var width: CGFloat = 200
    var beaten = true
    static func colors(_ stage: Int) -> (Color, Color) {
        [(Color(hex: 0x6E86E8), Color(hex: 0x3450BE)), (Color(hex: 0xF0BF55), Color(hex: 0xD9932A)), (Color(hex: 0x6DB28A), Color(hex: 0x37805A)),
         (Color(hex: 0x9C86D8), Color(hex: 0x5D479F)), (Color(hex: 0xF2A07F), Color(hex: 0xD9573B))][(max(stage, 1) - 1) % 5]
    }
    var body: some View {
        let c = Self.colors(stage), m = width * 0.075
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(colors: [c.0, c.1], startPoint: .top, endPoint: .bottom)
                Circle().fill(.white.opacity(0.16)).frame(width: width * 0.68)
                dragonImage(stage).resizable().scaledToFit().padding(width * 0.05).shadow(color: .black.opacity(0.25), radius: width * 0.03, y: width * 0.025)
            }
            .frame(width: width - m * 2, height: width * 0.86).clipped()
            HStack(spacing: 4) {
                Text(caption).font(AppFont.title(width * 0.085, .bold)).lineLimit(1).minimumScaleFactor(0.55)
                Spacer(minLength: 2)
                Text(number).font(AppFont.text(width * 0.075, .bold)).foregroundStyle(Color.muted).lineLimit(1).fixedSize()
            }
            .foregroundStyle(Color.ink).frame(height: width * 0.19).padding(.horizontal, 1)
        }
        .padding(.horizontal, m).padding(.top, m)
        .frame(width: width)
        .background { StampEdge().fill(Color(hex: 0xFFF6E4)).shadow(color: Color(hex: 0x5A3A1C, alpha: 0.24), radius: width * 0.05, y: width * 0.035) }
        .overlay(alignment: .topTrailing) { if beaten { Postmark().stroke(Color.ink.opacity(0.42), style: StrokeStyle(lineWidth: max(1, width * 0.01), lineCap: .round)).frame(width: width * 0.62, height: width * 0.3).rotationEffect(.degrees(-12)).offset(x: width * 0.12, y: width * 0.02) } }
        .accessibilityHidden(true)
    }
}

/// The post office's mark: two rings and wavy lines.
struct Postmark: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(); let d = r.height
        p.addEllipse(in: CGRect(x: r.minX, y: r.minY, width: d, height: d))
        p.addEllipse(in: CGRect(x: r.minX, y: r.minY, width: d, height: d).insetBy(dx: d * 0.13, dy: d * 0.13))
        for i in 0..<4 {
            let y = r.minY + d * (0.2 + 0.2 * CGFloat(i)), a = r.minX + d * 1.04, w = (r.maxX - a) / 3
            p.move(to: CGPoint(x: a, y: y))
            for k in 0..<3 { let x = a + w * CGFloat(k); p.addCurve(to: CGPoint(x: x + w, y: y), control1: CGPoint(x: x + w * 0.35, y: y - d * 0.09), control2: CGPoint(x: x + w * 0.65, y: y + d * 0.09)) }
        }
        return p
    }
}

/// Drops a stamp onto the page.
struct StampLanding<C: View>: View {
    var tilt: Double = -4
    @ViewBuilder var content: C
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var down = false
    var body: some View {
        content.rotationEffect(.degrees(down || still ? tilt : 14)).scaleEffect(down || still ? 1 : 1.7).opacity(down || still ? 1 : 0)
            .onAppear { withAnimation(.spring(response: 0.42, dampingFraction: 0.6).delay(0.25)) { down = true } }
            .sensoryFeedback(.impact(weight: .heavy), trigger: down)
    }
}

// MARK: - Cards and bubbles

/// A tinted card with a character climbing out of its top edge.
struct PopCard<Art: View, C: View>: View {
    var colors: (Color, Color)
    var rise: CGFloat
    @ViewBuilder var art: Art
    @ViewBuilder var content: C
    var body: some View {
        VStack(spacing: 0) {
            art.zIndex(1)
            content.padding(.top, 16).padding(.horizontal, 20).padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity)
        .background {
            let shape = RoundedRectangle(cornerRadius: 34, style: .continuous)
            shape.fill(LinearGradient(colors: [colors.0.mix(.white, 0.62), colors.0.mix(.white, 0.78)], startPoint: .top, endPoint: .bottom))
                .overlay(shape.strokeBorder(.white.opacity(0.9), lineWidth: 1.5)).compositingGroup()
                .shadow(color: colors.1.opacity(0.18), radius: 18, y: 10).padding(.top, rise)
        }
    }
}

struct SpeechBubble: View {
    var text: String
    var color: Color = .brand
    var body: some View {
        Text(text).font(AppFont.title(ts(17), .bold)).lineLimit(1).minimumScaleFactor(0.55).foregroundStyle(color).padding(.horizontal, 16).padding(.vertical, 11)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 4, bottomTrailingRadius: 20, topTrailingRadius: 20, style: .continuous).fill(.white)
                    .shadow(color: .cardShadow, radius: 8, y: 5)
            }
    }
}

extension Color {
    /// iOS 17 has no built-in color mixing.
    func mix(_ other: Color, _ t: Double) -> Color {
        var a = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0)), b = a
        UIColor(self).getRed(&a.0, green: &a.1, blue: &a.2, alpha: &a.3); UIColor(other).getRed(&b.0, green: &b.1, blue: &b.2, alpha: &b.3)
        return Color(red: a.0 + (b.0 - a.0) * t, green: a.1 + (b.1 - a.1) * t, blue: a.2 + (b.2 - a.2) * t).opacity(a.3 + (b.3 - a.3) * t)
    }
}
