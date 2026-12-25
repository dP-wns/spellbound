import SwiftUI

// The Living Spellbook: shared measures, type, rules and small controls.
// One margin, one card shape, a few text sizes. Depth comes from Look/Depth.swift. Red is the dragon, blue is you (and what you tap).

enum BookPage {
    static let margin: CGFloat = 18
    static let line: CGFloat = 1.5
    /// Room at the end of a page, so the last card can scroll clear of the floating dock.
    static var dockRoom: CGFloat { ts(BookSize.tab) + 78 }
}

/// The only text sizes used in the book. Always through ts().
enum BookSize {
    static let tab: CGFloat = 11
    static let caption: CGFloat = 13
    static let body: CGFloat = 16
    static let lead: CGFloat = 20
    static let title: CGFloat = 34
    static let number: CGFloat = 54
}

/// Colors that only the book needs. The rest come from LookPalette.
enum BookInk {
    static let night = Color(hex: 0x1F1A3A)
    static let nightRaised = Color(hex: 0x2E2857)
    static let cream = Color(hex: 0xF6EEDC)
    static let creamQuiet = Color(hex: 0xC9C0CE)
    static let creamEdge = Color(hex: 0xA79F92)
}

extension Font {
    static func bookSerif(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { AppFont.title(ts(size), weight) }
    static func bookSans(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { AppFont.text(ts(size), weight) }
}

/// A sentence made of plain and colored parts.
struct BookProse: View {
    struct Part { var text: String; var color: Color?; init(_ t: String, _ c: Color? = nil) { text = t; color = c } }
    var parts: [Part]
    var size: CGFloat = 18
    var body: some View {
        Text(parts.reduce(into: AttributedString()) { out, p in
            var a = AttributedString(p.text)
            if let c = p.color { a.foregroundColor = c; a.font = .bookSans(size, .bold) }
            out += a
        })
        .font(.bookSans(size, .medium)).foregroundStyle(Color.ink)
        .lineSpacing(ts(4)).fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Thin line between rows.
struct BookLine: View {
    var color: Color = .line
    var body: some View { Rectangle().fill(color).frame(height: 1).accessibilityHidden(true) }
}

/// One part of a page: a floating card with a serif title.
struct BookSection<C: View, T: View>: View {
    var title: String
    @ViewBuilder var trailing: T
    @ViewBuilder var content: C
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(title).font(.bookSerif(BookSize.lead)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                trailing.font(.bookSans(BookSize.caption)).foregroundStyle(Color.muted)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .floatCard()
        .padding(.top, 16)
    }
}
extension BookSection where T == Text {
    init(_ title: String, note: String = "", @ViewBuilder content: () -> C) {
        self.init(title: title, trailing: { Text(note) }, content: content)
    }
}

/// A groove that fills with color.
struct BookBar: View {
    var value: Double
    var color: Color = .fire
    var ink: Color = .ink
    var height: CGFloat = 12
    var body: some View { GlossBar(value: value, colors: [color], height: height, track: ink.opacity(0.12)) }
}

/// Table-of-contents row: words, dots, value.
struct BookLeader: View {
    var label: String
    var value: String
    var valueColor: Color = .ink
    var ink: Color = .ink
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(label).font(.bookSans(BookSize.body)).foregroundStyle(ink).lineLimit(1).layoutPriority(1)
            BookDots(color: ink)
            Text(value).font(.bookSerif(BookSize.body)).foregroundStyle(valueColor).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7).layoutPriority(1)
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("\(label): \(value)")
    }
}
struct BookDots: View {
    var color: Color = .ink
    var body: some View {
        BookDotLine().stroke(color.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [0.1, 5]))
            .frame(height: 2).frame(minWidth: 12, maxWidth: .infinity).accessibilityHidden(true)
    }
}
private struct BookDotLine: Shape {
    func path(in r: CGRect) -> Path { Path { p in p.move(to: CGPoint(x: 0, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)) } }
}

/// Text you can tap: blue, at least 44 points tall.
struct BookLinkStyle: ButtonStyle {
    var color: Color = .brand
    var side: Alignment = .center
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bookSans(BookSize.body, .semibold)).foregroundStyle(color)
            .frame(minWidth: 44, minHeight: 44, alignment: side).contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}
extension ButtonStyle where Self == BookLinkStyle {
    static var bookLink: BookLinkStyle { BookLinkStyle() }
}
extension ChunkyButton {
    /// The main button on a night page.
    static var bookNight: ChunkyButton { ChunkyButton(top: .white, mid: Color(hex: 0xEFE3CB), edge: .black, text: BookInk.night) }
}

/// A sunken tray: text fields and switches sit in it.
struct BookWell: View {
    var radius: CGFloat = 18
    var edge: Color = .clear
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        shape.fill(Color(hex: 0xF0EDF5).shadow(.inner(color: Color(hex: 0x2A2140, alpha: 0.22), radius: 3, y: 2)))
            .overlay(shape.strokeBorder(edge, lineWidth: 2))
    }
}

/// Round glass close button with a 44 point target.
struct BookCloseButton: View {
    var color: Color = .ink
    var label = "Close"
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundStyle(color)
                .frame(width: 44, height: 44).contentShape(Circle()).glassSurface(Circle())
        }
        .buttonStyle(.press).accessibilityLabel(label)
    }
}

enum BookText {
    /// Preset spells carry an emoji in their name. The book shows only the words.
    static func plain(_ s: String) -> String {
        let t = String(s.drop { c in !(c.isLetter || c.isNumber) })
        return t.isEmpty ? (s.isEmpty ? "Untitled spell" : s) : t
    }
    static func times(_ d: Double) -> String { "×" + String(format: "%.1f", d) }
    static func count(_ n: Int, _ one: String, _ many: String? = nil) -> String { "\(n.formatted()) \(n == 1 ? one : many ?? one + "s")" }
    /// "2026-12-23" as "Wednesday, December 23".
    static func date(_ key: String, short: Bool = false) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: key) else { return key }
        return short ? d.formatted(.dateTime.month(.abbreviated).day()) : d.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }
}
