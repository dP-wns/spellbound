import SwiftUI

/// Is the all-day seal really on? Read back from iOS after every change, not assumed.
enum SealStatus: Equatable { case noApps, working, onBreak, broken }

/// One line for the Battle screen: "Seal is working", or one button that repairs it.
struct SealStatusLine: View {
    @EnvironmentObject var game: GameModel
    var body: some View {
        switch game.sealStatus {
        case .noApps, .onBreak: EmptyView()   // the checklist and the break banner already say this
        case .working:
            Label("Seal is working", systemImage: "checkmark.shield.fill")
                .font(AppFont.text(ts(13), .semibold)).foregroundStyle(Color.good)
        case .broken:
            Button { Task { await game.fixSeal() } } label: {
                Label("Your apps are not sealed. Fix my seal", systemImage: "exclamationmark.shield.fill")
                    .font(AppFont.text(ts(14), .bold)).foregroundStyle(Color.onFire)
                    .padding(.horizontal, 14).frame(minHeight: 44).background(Capsule().fill(Color.fire))
            }
            .buttonStyle(.plain)
        }
    }
}

/// Settings that used to be setup pages. Shown in Me.
struct SetupSettings: View {
    @EnvironmentObject var game: GameModel
    @AppStorage("challenge") private var challenge = "random"
    @AppStorage("arena") private var arena = ArenaTheme.volcano.rawValue
    @AppStorage("onboarded") private var onboarded = false
    @AppStorage("setupStep") private var setupStep = 0
    var body: some View {
        VStack(spacing: 0) {
            if let e = game.lastError {
                Text(e).font(AppFont.text(ts(15))).foregroundStyle(Color.fire2)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(14)
            }
            row("Break challenge") {
                Menu {
                    Picker("Break challenge", selection: $challenge) {
                        Text("Surprise me").tag("random")
                        ForEach(ChallengeKind.allCases.filter { $0 != .riddle }) { Text($0.title).tag($0.rawValue) }
                    }
                } label: {
                    HStack(spacing: 6) { Text(ChallengeKind(rawValue: challenge)?.title ?? "Surprise me"); Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .semibold)) }
                        .foregroundStyle(Color.muted).frame(minHeight: 44).contentShape(Rectangle())
                }
            }
            row("Battlefield") {
                Menu {
                    Picker("Battlefield", selection: $arena) { ForEach(ArenaTheme.allCases) { Text($0.name).tag($0.rawValue) } }
                } label: {
                    HStack(spacing: 6) { Text((ArenaTheme(rawValue: arena) ?? .volcano).name); Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .semibold)) }
                        .foregroundStyle(Color.muted).frame(minHeight: 44).contentShape(Rectangle())
                }
            }
            #if DEBUG
            row("Replay setup (test)") {
                Button("Start") { setupStep = 0; onboarded = false }.foregroundStyle(Color.brand).frame(minHeight: 44)
            }
            #endif
        }
        .font(AppFont.text(ts(16)))
    }
    private func row<C: View>(_ t: String, @ViewBuilder _ c: () -> C) -> some View {
        HStack { Text(t).font(AppFont.text(ts(16), .semibold)).foregroundStyle(Color.ink); Spacer(); c() }
            .padding(.horizontal, 14).padding(.vertical, 4)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 1) }
    }
}
