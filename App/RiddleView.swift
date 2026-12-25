import SwiftUI

/// Emergency unlock: 10 typed questions, 3 hearts.
struct RiddleView: View {
    var spell: Spell?
    var onFinish: (Bool) -> Void

    @State private var n = 0
    @State private var hearts = 3
    @State private var answer = ""
    @State private var wrong = false
    @State private var results: [Bool] = []

    static let questions: [(cat: String, q: String, hint: String, a: [String])] = [
        ("Geography", "What is the capital city of Kazakhstan?", "It changed its name twice since 2019.", ["astana"]),
        ("Math", "What is 17 × 23 − 94?", "No calculator app? Use Safari.", ["297"]),
        ("History", "In what year did the Berlin Wall fall?", "", ["1989"]),
        ("Words", "Type \"procrastination\" backwards.", "Every letter counts.", ["noitanitsarcorp"]),
        ("Science", "What is the chemical symbol for tungsten?", "", ["w"]),
        ("Space", "How many moons does Mars have?", "", ["2", "two"]),
        ("Geography", "Which country has the most islands in the world?", "", ["sweden"]),
        ("Math", "What is 2 to the power of 13?", "", ["8192"]),
        ("Culture", "Who painted \"The Starry Night\"?", "Last name is enough.", ["van gogh", "gogh", "vincent van gogh"]),
        ("Words", "How many letters are in \"unbelievable\"?", "", ["12", "twelve"]),
    ]
    private let says = ["Go on, look it up. I'll wait. Your scroll won't.", "Still here? Most wizards quit by now.",
                        "Is a 15-second video really worth this?", "You could be asleep right now.", "Fine. You're stubborn. I respect it."]

    var body: some View {
        let q = Self.questions[n]
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button("✕ Give up") { onFinish(false) }.foregroundStyle(Color.muted)
                Spacer()
                Text("Question \(n + 1) of 10").font(AppFont.text(ts(14), .bold))
                Spacer()
                Chip(text: "❤ \(hearts)", color: .hp)
            }
            HStack(spacing: 4) {
                ForEach(0..<10, id: \.self) { i in
                    Capsule().fill(i < results.count ? (results[i] ? Color.good : Color.hp) : (i == n ? Color.mana : Color.ink.opacity(0.08)))
                        .frame(height: 6)
                }
            }
            HStack(alignment: .top, spacing: 10) {
                dragonImage(1).resizable().scaledToFit().frame(width: 60)
                Text("\"\(says[min(n / 2, says.count - 1)])\"").font(AppFont.text(ts(13), .semibold))
                    .foregroundStyle(Color.ink).padding(10).background(RoundedRectangle(cornerRadius: 14).fill(Color.panel))
            }
            Text(q.cat.uppercased()).font(AppFont.text(ts(13), .bold)).kerning(1).foregroundStyle(Color.mana)
            Text(q.q).font(AppFont.text(ts(22), .bold))
            if !q.hint.isEmpty { Text("Hint: \(q.hint)").font(AppFont.text(ts(13))).foregroundStyle(Color.muted) }
            TextField("Type your answer", text: $answer, prompt: Text("Type your answer").foregroundStyle(Color.muted))
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .padding(14).background(BookWell())
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(wrong ? Color.hp : Color.ink.opacity(0.1), lineWidth: 1.5))
                .onSubmit(check)
            Spacer()
            Button("Check answer", action: check).buttonStyle(ChunkyButton(top: Color(hex: 0x9AA6FF), mid: .mana, edge: Color(hex: 0x3A44B0), text: .white))
            Button("Skip (costs ❤)") { next(false) }.frame(maxWidth: .infinity).foregroundStyle(Color.muted)
        }
        .padding(20)
        .background(Air())
        .preferredColorScheme(.light)
    }

    private func check() {
        let v = answer.trimmingCharacters(in: .whitespaces).lowercased()
        guard !v.isEmpty else { return }
        next(Self.questions[n].a.contains(v))
    }

    private func next(_ ok: Bool) {
        results.append(ok)
        answer = ""
        wrong = !ok
        if !ok { hearts -= 1; if hearts <= 0 { onFinish(false); return } }
        if n + 1 >= Self.questions.count { onFinish(true); return }
        n += 1
    }
}
