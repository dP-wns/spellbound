import SwiftUI

/// Battlefield themes ("starter world" gift in onboarding). Cosmetic only.
enum ArenaTheme: String, CaseIterable, Identifiable {
    case volcano, frost, forest, night
    var id: String { rawValue }
    var name: String { ["volcano": "Fire Volcano", "frost": "Frost Peak", "forest": "Green Valley", "night": "Star Night"][rawValue]! }
    var emoji: String { ["volcano": "🌋", "frost": "🏔️", "forest": "🌳", "night": "🌌"][rawValue]! }

    var sky: [Color] {
        switch self {
        case .volcano: return [Color(hex: 0xFF9E6B), Color(hex: 0xFFD9B8)]
        case .frost: return [Color(hex: 0x7CC6FF), Color(hex: 0xDDF2FF)]
        case .forest: return [Color(hex: 0x8ED8FF), Color(hex: 0xD8F4FF)]
        case .night: return [Color(hex: 0x2E2466), Color(hex: 0x6E5BD0)]
        }
    }
    var mountains: (back: Color, front: Color, snow: Color) {
        switch self {
        case .volcano: return (Color(hex: 0xB0604A), Color(hex: 0x8A4334), Color(hex: 0xFF7A3D))
        case .frost: return (Color(hex: 0x9CB9D8), Color(hex: 0x7397BF), .white)
        case .forest: return (Color(hex: 0x9BB8D6), Color(hex: 0x7A9CC4), .white)
        case .night: return (Color(hex: 0x4A3D8F), Color(hex: 0x372C70), Color(hex: 0xC8BFFF))
        }
    }
    var ground: [Color] {
        switch self {
        case .volcano: return [Color(hex: 0xE39A5C), Color(hex: 0xC9733D)]
        case .frost: return [Color(hex: 0xF4FAFF), Color(hex: 0xCFE6F7)]
        case .forest: return [Color(hex: 0x86D35F), Color(hex: 0x5DBB46)]
        case .night: return [Color(hex: 0x5B4BA8), Color(hex: 0x3F3285)]
        }
    }
    /// Backdrop color for the content area below the scene (matches the ground).
    var floor: Color {
        switch self {
        case .volcano: return Color(hex: 0xC9733D)
        case .frost: return Color(hex: 0xBFD9EE)
        case .forest: return Color(hex: 0x5DBB46)
        case .night: return Color(hex: 0x3F3285)
        }
    }
    var colors: [Color] { sky + ground }
    static var current: ArenaTheme { ArenaTheme(rawValue: UserDefaults.standard.string(forKey: "arena") ?? "") ?? .volcano }
}

/// A full landscape: sky, two mountain ranges with snowy tops, ground, trees, a sun or stars.
struct WorldScene: View {
    var theme: ArenaTheme
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let horizon = h * 0.62
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: theme.sky, startPoint: .top, endPoint: .bottom)
                if theme == .night {
                    ForEach(0..<24, id: \.self) { i in
                        Circle().fill(.white.opacity(i % 3 == 0 ? 0.9 : 0.5))
                            .frame(width: CGFloat(1.5 + Double(i % 3)), height: CGFloat(1.5 + Double(i % 3)))
                            .position(x: CGFloat((i * 47) % Int(max(w, 1))), y: CGFloat((i * 29) % Int(max(horizon * 0.8, 1))))
                    }
                    Circle().fill(Color(hex: 0xFFF6D6)).frame(width: 40).position(x: w * 0.14, y: h * 0.25)
                } else {
                    Circle().fill(Color.white.opacity(0.85)).frame(width: 46).blur(radius: 1).position(x: w * 0.14, y: h * 0.26)
                    Cloud().fill(.white.opacity(0.9)).frame(width: 90, height: 30).position(x: w * 0.3, y: h * 0.21)
                    Cloud().fill(.white.opacity(0.75)).frame(width: 70, height: 24).position(x: w * 0.6, y: h * 0.22)
                }
                Mountains(peaks: [0.1, 0.32, 0.55, 0.78, 0.98], heights: [0.55, 0.8, 0.6, 0.9, 0.5])
                    .fill(theme.mountains.back)
                    .frame(width: w, height: horizon * 0.55).offset(y: horizon * 0.45)
                Mountains(peaks: [0.0, 0.22, 0.45, 0.68, 0.9], heights: [0.4, 0.7, 0.45, 0.75, 0.55], snow: true)
                    .fill(theme.mountains.front)
                    .frame(width: w, height: horizon * 0.42).offset(y: horizon * 0.58)
                Mountains(peaks: [0.22, 0.68], heights: [0.7, 0.75], snow: true, capOnly: true)
                    .fill(theme.mountains.snow.opacity(theme == .volcano ? 0.85 : 1))
                    .frame(width: w, height: horizon * 0.42).offset(y: horizon * 0.58)
                Rectangle().fill(LinearGradient(colors: theme.ground, startPoint: .top, endPoint: .bottom))
                    .frame(width: w, height: h - horizon).offset(y: horizon)
                Ellipse().fill(theme.ground[0]).frame(width: w * 1.4, height: 60).position(x: w / 2, y: horizon + 4)
                if theme == .forest || theme == .frost {
                    ForEach([0.06, 0.93], id: \.self) { x in
                        Tree(snow: theme == .frost).frame(width: 46, height: 70).position(x: w * x, y: horizon - 18)
                    }
                }
            }
        }
        .clipped()
    }
}

private struct Mountains: Shape {
    var peaks: [Double]
    var heights: [Double]
    var snow = false
    var capOnly = false
    func path(in r: CGRect) -> Path {
        var p = Path()
        if capOnly {
            for (x, hgt) in zip(peaks, heights) {
                let px = r.width * x, py = r.height * (1 - hgt)
                let cw = r.width * 0.07
                p.move(to: CGPoint(x: px, y: py))
                p.addLine(to: CGPoint(x: px + cw, y: py + cw * 0.9))
                p.addLine(to: CGPoint(x: px + cw * 0.4, y: py + cw * 0.7))
                p.addLine(to: CGPoint(x: px, y: py + cw))
                p.addLine(to: CGPoint(x: px - cw * 0.4, y: py + cw * 0.7))
                p.addLine(to: CGPoint(x: px - cw, y: py + cw * 0.9))
                p.closeSubpath()
            }
            return p
        }
        p.move(to: CGPoint(x: 0, y: r.height))
        for (x, hgt) in zip(peaks, heights) {
            p.addLine(to: CGPoint(x: r.width * x, y: r.height * (1 - hgt)))
        }
        p.addLine(to: CGPoint(x: r.width, y: r.height))
        p.closeSubpath()
        return p
    }
}

private struct Cloud: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addEllipse(in: CGRect(x: 0, y: r.height * 0.35, width: r.width * 0.5, height: r.height * 0.65))
        p.addEllipse(in: CGRect(x: r.width * 0.25, y: 0, width: r.width * 0.45, height: r.height * 0.9))
        p.addEllipse(in: CGRect(x: r.width * 0.5, y: r.height * 0.3, width: r.width * 0.5, height: r.height * 0.7))
        return p
    }
}

private struct Tree: View {
    var snow: Bool
    var body: some View {
        VStack(spacing: -4) {
            ZStack {
                Triangle().fill(Color(hex: 0x2F8A3E)).frame(width: 46, height: 40)
                if snow { Triangle().fill(.white).frame(width: 18, height: 14).offset(y: -13) }
            }
            Triangle().fill(Color(hex: 0x27773A)).frame(width: 52, height: 34)
            Rectangle().fill(Color(hex: 0x7A4E2D)).frame(width: 8, height: 10)
        }
    }
}

private struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in p.move(to: CGPoint(x: r.midX, y: 0)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: 0, y: r.maxY)); p.closeSubpath() }
    }
}

/// Kept for older call sites: the arena box now draws the world scene.
struct ArenaBackground: View {
    var theme: ArenaTheme
    var body: some View { WorldScene(theme: theme) }
}
