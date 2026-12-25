import SwiftUI

/// Quick challenges you beat to earn a short break (like Brainrot's mini-games).
enum ChallengeKind: String, CaseIterable, Identifiable {
    case breathe, type, tap, question, riddle
    var id: String { rawValue }
    var title: String {
        switch self {
        case .breathe: return "Calm the dragon"
        case .type: return "Say it out loud"
        case .tap: return "Poke it awake"
        case .question: return "One hard question"
        case .riddle: return "The full Riddle"
        }
    }
    var sub: String {
        switch self {
        case .breathe: return "Hold for 8 seconds and breathe"
        case .type: return "Type a sentence word for word"
        case .tap: return "Tap the dragon 20 times"
        case .question: return "Look up one answer"
        case .riddle: return "10 questions · hardest"
        }
    }
    var icon: String {
        switch self {
        case .breathe: return "wind"
        case .type: return "keyboard"
        case .tap: return "hand.tap.fill"
        case .question: return "questionmark.bubble.fill"
        case .riddle: return "puzzlepiece.extension.fill"
        }
    }
    /// The user's choice in Settings: "random" or one kind.
    static func pick() -> ChallengeKind {
        let saved = UserDefaults.standard.string(forKey: "challenge") ?? "random"
        if let k = ChallengeKind(rawValue: saved) { return k }
        return [.breathe, .type, .tap, .question].randomElement()!
    }
}

struct ChallengeView: View {
    var kind: ChallengeKind
    var onFinish: (Bool) -> Void

    var body: some View {
        Group {
            switch kind {
            case .breathe: BreatheChallenge(onFinish: onFinish)
            case .type: TypeChallenge(onFinish: onFinish)
            case .tap: TapChallenge(onFinish: onFinish)
            case .question: QuestionChallenge(onFinish: onFinish)
            case .riddle: RiddleView(spell: nil, onFinish: onFinish)
            }
        }
        .preferredColorScheme(.light)
        .sensoryFeedback(.selection, trigger: kind)
    }
}

private struct ChallengeFrame<C: View>: View {
    var title: String
    var sub: String
    var onGiveUp: () -> Void
    @ViewBuilder var content: C
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button(action: onGiveUp) { Label("Give up", systemImage: "xmark").font(AppFont.text(ts(15), .semibold)).foregroundStyle(Color.ink).padding(.horizontal, 16).frame(minHeight: 44).contentShape(Capsule()).glassSurface(Capsule(), tint: .white.opacity(0.35)) }.buttonStyle(.press)
                Spacer()
            }
            VStack(spacing: 6) {
                Text(title).font(AppFont.title(ts(28), .bold)).foregroundStyle(Color.ink)
                Text(sub).font(AppFont.text(ts(15))).foregroundStyle(Color.muted).multilineTextAlignment(.center)
            }
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Meadow(hillHeight: 110).ignoresSafeArea())
    }
}

/// Hold a button for 8 seconds while the circle fills.
struct BreatheChallenge: View {
    var onFinish: (Bool) -> Void
    @State private var progress = 0.0
    @State private var holding = false
    @State private var timer: Timer?

    var body: some View {
        ChallengeFrame(title: "Calm the dragon", sub: "Press and hold. Breathe in… and out.\nIf you let go, it starts over.", onGiveUp: { onFinish(false) }) {
            Spacer()
            ZStack {
                Circle().stroke(Color.ink.opacity(0.08), lineWidth: 14)
                Circle().trim(from: 0, to: progress).stroke(Color.mana, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90)).shadow(color: .mana.opacity(0.6), radius: 10)
                dragonImage(Store.state().stage).resizable().scaledToFit().padding(50)
                    .scaleEffect(holding ? 0.9 : 1).animation(.easeInOut(duration: 2).repeatForever(), value: holding)
            }
            .frame(width: 270, height: 270)
            Text(holding ? (Int(progress * 8) % 4 < 2 ? "Breathe in…" : "Breathe out…") : "Hold the button")
                .font(AppFont.text(ts(18), .semibold)).foregroundStyle(Color.mana)
            Spacer()
            Text(holding ? "Keep holding" : "Hold to breathe")
                .font(AppFont.text(ts(17), .heavy)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 18)
                .background(Capsule().fill(holding ? Color.brandEdge : Color.brand).lit(Capsule(), 0.7).shadow(color: Color.brandEdge.opacity(holding ? 0.2 : 0.38), radius: holding ? 5 : 14, y: holding ? 2 : 9))
                .onLongPressGesture(minimumDuration: 60, pressing: { p in p ? start() : stop() }, perform: {})
        }
    }

    private func start() {
        holding = true
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { t in
            Task { @MainActor in
                progress = min(1, progress + 0.05 / 8)
                if progress >= 1 { t.invalidate(); onFinish(true) }
            }
        }
    }
    private func stop() {
        holding = false
        timer?.invalidate()
        if progress < 1 { withAnimation { progress = 0 } }
    }
}

/// Type a sentence exactly.
struct TypeChallenge: View {
    var onFinish: (Bool) -> Void
    @State private var text = ""
    @State private var line = ["I am choosing to scroll right now.", "The dragon is getting stronger because of me.", "I could be doing something better with this time."].randomElement()!

    var body: some View {
        ChallengeFrame(title: "Say it out loud", sub: "Type this sentence exactly to earn a break.", onGiveUp: { onFinish(false) }) {
            Text("“\(line)”").font(AppFont.text(ts(22), .bold)).multilineTextAlignment(.center)
                .padding(4).frame(maxWidth: .infinity).glass(radius: 20, pad: 16)
            TextField("Type it here", text: $text, prompt: Text("Type it here").foregroundStyle(Color.muted), axis: .vertical)
                .font(AppFont.text(ts(18))).autocorrectionDisabled().textInputAutocapitalization(.never)
                .padding(16).background(BookWell())
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(matches ? Color.good : Color.ink.opacity(0.1), lineWidth: 1.5))
            Spacer()
            Button("Done") { onFinish(true) }.buttonStyle(ChunkyButton()).disabled(!matches)
        }
    }
    private var matches: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == line.lowercased()
    }
}

/// Tap the dragon 20 times.
struct TapChallenge: View {
    var onFinish: (Bool) -> Void
    @State private var taps = 0
    @State private var bump = false
    private let goal = 20
    var body: some View {
        ChallengeFrame(title: "Poke it awake", sub: "Tap the dragon \(goal) times. It really doesn't want to let you in.", onGiveUp: { onFinish(false) }) {
            Spacer()
            dragonImage(Store.state().stage).resizable().scaledToFit().frame(width: 240)
                .scaleEffect(bump ? 0.9 : 1)
                .sensoryFeedback(.impact(weight: .light), trigger: taps)
                .onTapGesture {
                    taps += 1
                    withAnimation(.spring(duration: 0.15)) { bump = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { bump = false }
                    if taps >= goal { onFinish(true) }
                }
            GlossBar(value: Double(taps) / Double(goal), colors: [Color(hex: 0xC2262B), .hp], height: 14, segments: 10).padding(.horizontal, 30)
            Text("\(taps) / \(goal)").font(AppFont.text(ts(22), .heavy)).foregroundStyle(Color.fire2)
            Spacer()
        }
    }
}

/// One hard question you have to look up.
struct QuestionChallenge: View {
    var onFinish: (Bool) -> Void
    @State private var q = RiddleView.questions.randomElement()!
    @State private var answer = ""
    @State private var wrong = 0
    var body: some View {
        ChallengeFrame(title: "One hard question", sub: "Look it up. Three wrong answers and the gate stays shut.", onGiveUp: { onFinish(false) }) {
            VStack(alignment: .leading, spacing: 10) {
                Text(q.cat.uppercased()).font(AppFont.text(ts(12), .heavy)).kerning(1.2).foregroundStyle(Color.mana)
                Text(q.q).font(AppFont.text(ts(22), .bold))
                if !q.hint.isEmpty { Text("Hint: \(q.hint)").font(AppFont.text(ts(14))).foregroundStyle(Color.muted) }
            }
            .frame(maxWidth: .infinity, alignment: .leading).glass(radius: 18, pad: 16)
            TextField("Your answer", text: $answer, prompt: Text("Your answer").foregroundStyle(Color.muted))
                .font(AppFont.text(ts(18))).autocorrectionDisabled().textInputAutocapitalization(.never)
                .padding(16).background(BookWell())
                .onSubmit(check)
            if wrong > 0 { Text("Wrong · \(3 - wrong) tries left").font(AppFont.text(ts(14), .semibold)).foregroundStyle(Color.hp) }
            Spacer()
            Button("Check", action: check).buttonStyle(ChunkyButton())
                .disabled(answer.isEmpty)
        }
    }
    private func check() {
        let v = answer.trimmingCharacters(in: .whitespaces).lowercased()
        if q.a.contains(v) { onFinish(true) } else { wrong += 1; answer = ""; if wrong >= 3 { onFinish(false) } }
    }
}
