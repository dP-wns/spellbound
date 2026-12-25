import SwiftUI

/// Drawn look-alikes of popular app icons, for illustrations, bundles and guides.
/// (Real icons of the user's own picked apps come from Screen Time via `Label(token)`.)
enum Brand: String, CaseIterable {
    case instagram, youtube, tiktok, x, threads, facebook, kakaotalk, webtoon, kakaopage
    case coupang, musinsa, amazon, netflix, games, snapchat, safari, phone, messages, settings

    var name: String {
        switch self {
        case .instagram: return "Instagram"
        case .youtube: return "YouTube"
        case .tiktok: return "TikTok"
        case .x: return "X"
        case .threads: return "Threads"
        case .facebook: return "Facebook"
        case .kakaotalk: return "KakaoTalk"
        case .webtoon: return "Naver Webtoon"
        case .kakaopage: return "Kakao Page"
        case .coupang: return "Coupang"
        case .musinsa: return "Musinsa"
        case .amazon: return "Amazon"
        case .netflix: return "Netflix"
        case .games: return "Games"
        case .snapchat: return "Snapchat"
        case .safari: return "Safari"
        case .phone: return "Phone"
        case .messages: return "Messages"
        case .settings: return "Settings"
        }
    }
}

struct BrandIcon: View {
    var brand: Brand
    var size: CGFloat = 40

    var body: some View {
        let r = size * 0.225
        ZStack { content }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: r, style: .continuous).stroke(Color.black.opacity(0.06), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.12), radius: size * 0.06, y: size * 0.04)
    }

    @ViewBuilder private var content: some View {
        let s = size
        switch brand {
        case .instagram:
            RadialGradient(colors: [Color(hex: 0xFDF497), Color(hex: 0xFD5949), Color(hex: 0xD6249F), Color(hex: 0x285AEB)],
                           center: .init(x: 0.3, y: 1.07), startRadius: 0, endRadius: s * 1.25)
            RoundedRectangle(cornerRadius: s * 0.2, style: .continuous).stroke(.white, lineWidth: s * 0.075).frame(width: s * 0.6, height: s * 0.6)
            Circle().stroke(.white, lineWidth: s * 0.075).frame(width: s * 0.27, height: s * 0.27)
            Circle().fill(.white).frame(width: s * 0.07, height: s * 0.07).offset(x: s * 0.15, y: -s * 0.15)
        case .youtube:
            Color.white
            RoundedRectangle(cornerRadius: s * 0.15, style: .continuous).fill(Color(hex: 0xFF0033)).frame(width: s * 0.74, height: s * 0.52)
            PlayTriangle().fill(.white).frame(width: s * 0.22, height: s * 0.25).offset(x: s * 0.02)
        case .tiktok:
            Color.black
            Image(systemName: "music.note").font(.system(size: s * 0.52, weight: .black)).foregroundStyle(Color(hex: 0x25F4EE)).offset(x: -s * 0.025, y: -s * 0.02)
            Image(systemName: "music.note").font(.system(size: s * 0.52, weight: .black)).foregroundStyle(Color(hex: 0xFE2C55)).offset(x: s * 0.025, y: s * 0.02)
            Image(systemName: "music.note").font(.system(size: s * 0.52, weight: .black)).foregroundStyle(.white)
        case .x:
            Color.black
            Text("𝕏").font(.system(size: s * 0.55, weight: .bold)).foregroundStyle(.white)
        case .threads:
            Color.black
            Text("@").font(.system(size: s * 0.62, weight: .bold, design: .rounded)).foregroundStyle(.white).offset(y: -s * 0.03)
        case .facebook:
            Color(hex: 0x0866FF)
            Text("f").font(.system(size: s * 0.78, weight: .heavy)).foregroundStyle(.white).offset(x: s * 0.05, y: s * 0.1)
        case .kakaotalk:
            Color(hex: 0xFEE500)
            Ellipse().fill(Color(hex: 0x3C1E1E)).frame(width: s * 0.66, height: s * 0.52).offset(y: -s * 0.03)
            PlayTriangle().fill(Color(hex: 0x3C1E1E)).frame(width: s * 0.14, height: s * 0.14).rotationEffect(.degrees(120)).offset(x: -s * 0.14, y: s * 0.21)
            Text("TALK").font(.system(size: s * 0.14, weight: .black, design: .rounded)).foregroundStyle(Color(hex: 0xFEE500)).offset(y: -s * 0.03)
        case .webtoon:
            Color(hex: 0x00DC64)
            RoundedRectangle(cornerRadius: s * 0.1, style: .continuous).fill(.white).frame(width: s * 0.64, height: s * 0.48).offset(y: -s * 0.04)
            PlayTriangle().fill(.white).frame(width: s * 0.14, height: s * 0.14).rotationEffect(.degrees(90)).offset(x: -s * 0.16, y: s * 0.22)
            Text("W").font(.system(size: s * 0.34, weight: .black)).foregroundStyle(Color(hex: 0x00DC64)).offset(y: -s * 0.04)
        case .kakaopage:
            Color(hex: 0xFFD400)
            Text("P").font(.system(size: s * 0.56, weight: .black, design: .rounded)).foregroundStyle(.black)
        case .coupang:
            Color.white
            HStack(spacing: 0) {
                Text("c").foregroundStyle(Color(hex: 0x8B4513))
                Text("o").foregroundStyle(Color(hex: 0xE52528))
                Text("u").foregroundStyle(Color(hex: 0xF6A623))
                Text("p").foregroundStyle(Color(hex: 0x7DB83A))
            }
            .font(.system(size: s * 0.3, weight: .heavy, design: .rounded))
        case .musinsa:
            Color.black
            Text("MUSINSA").font(.system(size: s * 0.14, weight: .black)).foregroundStyle(.white).kerning(-0.3)
        case .amazon:
            Color(hex: 0x232F3E)
            Text("a").font(.system(size: s * 0.52, weight: .bold)).foregroundStyle(.white).offset(y: -s * 0.06)
            SmileArc().stroke(Color(hex: 0xFF9900), style: StrokeStyle(lineWidth: s * 0.06, lineCap: .round)).frame(width: s * 0.5, height: s * 0.14).offset(y: s * 0.2)
        case .netflix:
            Color.black
            Text("N").font(.system(size: s * 0.6, weight: .black)).foregroundStyle(Color(hex: 0xE50914))
        case .games:
            LinearGradient(colors: [Color(hex: 0x7EE27B), Color(hex: 0x1F9E5A)], startPoint: .top, endPoint: .bottom)
            Image(systemName: "gamecontroller.fill").font(.system(size: s * 0.46)).foregroundStyle(.white)
        case .snapchat:
            Color(hex: 0xFFFC00)
            Image(systemName: "theatermask.and.paintbrush.fill").font(.system(size: s * 0.4)).foregroundStyle(.white).shadow(color: .black.opacity(0.3), radius: 0.5)
        case .safari:
            LinearGradient(colors: [Color(hex: 0x5AC8FA), Color(hex: 0x0A84FF)], startPoint: .top, endPoint: .bottom)
            Image(systemName: "safari.fill").font(.system(size: s * 0.6)).foregroundStyle(.white)
        case .phone:
            LinearGradient(colors: [Color(hex: 0x6EE07A), Color(hex: 0x34C759)], startPoint: .top, endPoint: .bottom)
            Image(systemName: "phone.fill").font(.system(size: s * 0.46)).foregroundStyle(.white)
        case .messages:
            LinearGradient(colors: [Color(hex: 0x6EE07A), Color(hex: 0x34C759)], startPoint: .top, endPoint: .bottom)
            Image(systemName: "message.fill").font(.system(size: s * 0.46)).foregroundStyle(.white)
        case .settings:
            LinearGradient(colors: [Color(hex: 0xB0B0B8), Color(hex: 0x8E8E93)], startPoint: .top, endPoint: .bottom)
            Image(systemName: "gearshape.fill").font(.system(size: s * 0.56)).foregroundStyle(Color(hex: 0x3A3A3C))
        }
    }
}

private struct PlayTriangle: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in p.move(to: CGPoint(x: 0, y: 0)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)); p.addLine(to: CGPoint(x: 0, y: r.maxY)); p.closeSubpath() }
    }
}

private struct SmileArc: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in p.move(to: CGPoint(x: 0, y: 0)); p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.height * 0.2), control: CGPoint(x: r.midX, y: r.maxY * 1.6)) }
    }
}

/// A fanned stack of app icons (e.g. Instagram + YouTube + TikTok on the Short-form card).
struct IconStack: View {
    var brands: [Brand]
    var size: CGFloat = 40
    var body: some View {
        HStack(spacing: -size * 0.2) {
            ForEach(Array(brands.enumerated()), id: \.offset) { i, b in
                BrandIcon(brand: b, size: size)
                    .rotationEffect(.degrees(Double(i - (brands.count - 1) / 2) * 7))
                    .overlay(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous).stroke(.white, lineWidth: 2.5))
                    .zIndex(Double(brands.count - i))
            }
        }
    }
}
