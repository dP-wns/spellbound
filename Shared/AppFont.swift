import CoreText
import SwiftUI
import UIKit

/// The two fonts of the whole app, from the user's Font Pairing Pro list (both SIL OFL, so they may ship inside an app).
///   title: Fraunces, soft. Names, headings and big numbers.
///   text : Nunito. Everything you read or tap.
/// Korean falls back to Pretendard.
enum AppFont {
    static func title(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { Font(ui(size, weight, title: true)) }
    static func text(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { Font(ui(size, weight, title: false)) }

    /// Handwriting (Caveat), only for paper notes.
    static func hand(_ size: CGFloat) -> Font {
        guard let n = registered["Caveat"] else { return title(size, .medium) }
        return .custom(n, fixedSize: size).weight(.semibold)
    }

    /// Text with **bold** words. Custom fonts need the bold cut set by hand.
    static func rich(_ s: String, _ size: CGFloat, _ weight: Font.Weight = .regular) -> Text {
        var out = AttributedString()
        for (i, part) in s.components(separatedBy: "**").enumerated() {
            var a = AttributedString(part)
            a.font = text(size, i % 2 == 1 ? .bold : weight)
            out += a
        }
        return Text(out)
    }

    static func ui(_ size: CGFloat, _ weight: Font.Weight, title: Bool) -> UIFont {
        let bold = UIAccessibility.isBoldTextEnabled
        let key = "\(title)-\(size)-\(number(weight))-\(bold)" as NSString
        if let f = cache.object(forKey: key) { return f }
        _ = registered
        var axes: [NSNumber: NSNumber] = [:]
        func set(_ tag: String, _ v: Double) { axes[NSNumber(value: tag.utf8.reduce(UInt32(0)) { $0 << 8 | UInt32($1) })] = NSNumber(value: v) }
        let w = number(weight) + (bold ? 100 : 0)
        if title {
            set("wght", min(900, w)); set("SOFT", 100); set("WONK", 0)
            set("opsz", min(144, max(9, Double(size) * 1.6)))   // finer details only when it is big
        } else { set("wght", min(1000, w + 100)) }              // Nunito runs light on glass
        let d = UIFontDescriptor(fontAttributes: [
            .name: title ? "Fraunces" : "Nunito",
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): axes,
            .cascadeList: [UIFontDescriptor(fontAttributes: [.name: "Pretendard-SemiBold"])],
        ])
        let f = UIFont(descriptor: named(d, title: title), size: title ? size : size * 1.03)
        cache.setObject(f, forKey: key)
        return f
    }

    /// Asks the file for its real name, so a renamed font never silently turns into Helvetica.
    private static func named(_ d: UIFontDescriptor, title: Bool) -> UIFontDescriptor {
        guard let n = names[title ? "Fraunces" : "Nunito"] else { return UIFont.systemFont(ofSize: 16, weight: title ? .bold : .medium).fontDescriptor }
        return d.addingAttributes([.name: n])
    }
    private nonisolated(unsafe) static let cache = NSCache<NSString, UIFont>()
    private static let names: [String: String] = registered
    /// Loads the files that sit in this app or extension.
    private static let registered: [String: String] = {
        var out: [String: String] = [:]
        for (file, ext) in [("Fraunces", "ttf"), ("Nunito", "ttf"), ("Caveat", "ttf"), ("Pretendard-SemiBold", "otf")] {
            guard let u = Bundle.main.url(forResource: file, withExtension: ext) else { continue }
            CTFontManagerRegisterFontsForURL(u as CFURL, .process, nil)
            if let d = (CTFontManagerCreateFontDescriptorsFromURL(u as CFURL) as? [CTFontDescriptor])?.first { out[file] = CTFontDescriptorCopyAttribute(d, kCTFontNameAttribute) as? String }
        }
        return out
    }()
    private static func number(_ w: Font.Weight) -> Double {
        [.ultraLight: 200, .thin: 200, .light: 300, .regular: 400, .medium: 500, .semibold: 600, .bold: 700, .heavy: 800, .black: 900][w] ?? 400
    }
}
