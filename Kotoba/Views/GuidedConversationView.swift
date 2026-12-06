import SwiftUI

// Conversazione guidata: una scena, un obiettivo, cinque turni.
// Il profilo sceglie il livello; la scena cambia quando sei pronto.
struct GuidedConversationView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var engine = AbilityEngine.shared
    @StateObject private var speech = SpeechService()

    @State private var scenario = ConversationCatalog.all[0]
    @State private var messages: [ChatTurn] = []
    @State private var input = ""
    @State private var isThinking = false
    @State private var errorMessage: String?
    @State private var finished = false
    @State private var turnCount = 0
    @State private var beforeScore = 0.0
    @State private var afterScore = 0.0
    @State private var usedRepair = false
    @State private var started = false
    @State private var lastCorrection: String?
    @State private var lastHint: String?

    var body: some View {
        Group {
            if finished {
                summary
            } else {
                conversation
            }
        }
        .background(KotobaTheme.background.ignoresSafeArea())
        .navigationTitle(finished ? "Fatto" : "Conversazione")
        .navigationBarTitleDisplayMode(.inline)
        .task { startIfNeeded() }
        .onDisappear { speech.stop() }
    }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    scenarioHeader
                    ForEach(messages) { turn in
                        messageBubble(turn)
                            .id(turn.id)
                    }
                    if isThinking {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Momo sta pensando…")
                                .font(.caption)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                        .padding(.leading, 4)
                    }
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(KotobaTheme.review)
                    }
                }
                .padding(24)
            }
            .onChange(of: messages.count) {
                if let last = messages.last {
                    withAnimation(KotobaMotion.animation(reduceMotion: false)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            inputBar
        }
    }

    private var scenarioHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Livello \(scenario.level) · \(scenario.title)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KotobaTheme.action)
            Text(scenario.goal)
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text("Turno \(min(turnCount, scenario.maxTurns)) di \(scenario.maxTurns)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(KotobaTheme.border, lineWidth: 1))
    }

    private func messageBubble(_ turn: ChatTurn) -> some View {
        VStack(alignment: turn.role == .user ? .trailing : .leading, spacing: 4) {
            Text(turn.role == .user ? "Tu" : "Momo")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(KotobaTheme.secondaryText)
            VStack(alignment: .leading, spacing: 6) {
                if turn.role == .assistant, let romaji = turn.romaji {
                    Text(romaji)
                        .font(.system(.body, design: .default, weight: .semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    if let kana = turn.kana {
                        Text(kana)
                            .font(.caption)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    if let italian = turn.italian {
                        Text(italian)
                            .font(.caption)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    Button {
                        if let kana = turn.kana { speech.speak(kana: kana) }
                    } label: {
                        Label("Ascolta", systemImage: "speaker.wave.2.fill")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(KotobaPressStyle())
                    .foregroundStyle(KotobaTheme.action)
                } else {
                    Text(turn.text)
                        .font(.body)
                        .foregroundStyle(KotobaTheme.primaryText)
                }
            }
            .padding(14)
            .background(
                turn.role == .user ? KotobaTheme.action.opacity(0.12) : KotobaTheme.surface,
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(turn.role == .assistant ? KotobaTheme.border : KotobaTheme.action.opacity(0.2), lineWidth: 1)
            )
            if turn.role == .assistant {
                if let correction = lastCorrection, !correction.isEmpty {
                    Text(correction)
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.action)
                }
                if let hint = lastHint, !hint.isEmpty {
                    Text(hint)
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: turn.role == .user ? .trailing : .leading)
    }

    private var inputBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                TextField("Scrivi o parla…", text: $input, axis: .vertical)
                    .lineLimit(1...4)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.send)
                    .onSubmit { send() }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(KotobaTheme.border, lineWidth: 1))
                VoiceInputButton(text: $input, compact: true)
                Button {
                    send()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(KotobaTheme.action, in: Circle())
                }
                .buttonStyle(KotobaPressStyle())
                .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isThinking)
                .accessibilityLabel("Invia")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var summary: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Label("Conversazione finita", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(KotobaTheme.correct)
                Text("Da \(Int(beforeScore * 100))% a \(Int(afterScore * 100))%")
                    .font(.system(.largeTitle, design: .default, weight: .semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
                Text("Hai portato avanti \(max(1, turnCount)) turni in \(scenario.title.lowercased()). Il profilo si è aggiornato; non è un voto.")
                    .font(.body)
                    .foregroundStyle(KotobaTheme.secondaryText)
                if let weakest = engine.profile.weakest {
                    Text("Da rinforzare: \(weakest.name)")
                        .font(.subheadline)
                        .foregroundStyle(KotobaTheme.action)
                }
                if let next = engine.profile.nextLevelAt {
                    Text("Prossimo livello: \(Int(next * 100))%. Continua con una scena un po' più difficile quando vuoi.")
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
                HStack(spacing: 12) {
                    Button("Un'altra scena") {
                        restart()
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)
                    Button("Chiudi") {
                        dismiss()
                    }
                    .buttonStyle(.glass)
                    .tint(KotobaTheme.action)
                }
            }
            .padding(24)
        }
    }

    private func startIfNeeded() {
        guard !started else { return }
        started = true
        beforeScore = engine.profile.overall
        startNewScenario()
    }

    private func startNewScenario() {
        scenario = ConversationCatalog.next(level: engine.recommendedScenarioLevel)
        let opening = ChatTurn(
            role: .assistant,
            text: scenario.openingRomaji,
            kana: scenario.openingKana,
            romaji: scenario.openingRomaji,
            italian: scenario.openingItaliano
        )
        messages = [opening]
        turnCount = 0
        usedRepair = false
        lastCorrection = nil
        lastHint = nil
        finished = false
        errorMessage = nil
        speech.speak(kana: scenario.openingKana)
    }

    private func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isThinking, !finished else { return }
        if text.lowercased().contains("mou ichido") || text.lowercased().contains("wakarimasen") || text.lowercased().contains("sumimasen") {
            usedRepair = true
        }
        messages.append(ChatTurn(role: .user, text: text))
        input = ""
        isThinking = true
        errorMessage = nil

        Task { @MainActor in
            do {
                let reply = try await GuidedChatClient.reply(scenario: scenario, history: messages)
                messages.append(ChatTurn(
                    role: .assistant,
                    text: reply.romaji,
                    kana: reply.kana,
                    romaji: reply.romaji,
                    italian: reply.italiano
                ))
                lastCorrection = reply.correzione
                lastHint = reply.suggerimento
                turnCount += 1
                speech.speak(kana: reply.kana)
                isThinking = false
                if reply.fine == true || turnCount >= scenario.maxTurns {
                    finish()
                }
            } catch {
                isThinking = false
                errorMessage = error.localizedDescription
            }
        }
    }

    private func finish() {
        afterScore = engine.profile.overall
        engine.recordConversation(
            understood: 0.8,
            difficulty: scenario.difficulty,
            turns: max(1, turnCount),
            latency: 2.5,
            usedRepair: usedRepair,
            isCheck: true
        )
        afterScore = engine.profile.overall
        finished = true
    }

    private func restart() {
        beforeScore = engine.profile.overall
        startNewScenario()
    }
}
