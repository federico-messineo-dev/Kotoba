import SwiftData
import SwiftUI

// Momo: cinque scambi brevi, voce iOS in ingresso e TTS in uscita.
// Aperto da ExploreView; nessun dato persistito, nessun personaggio protetto.
struct ChatView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Card.createdAt) private var cards: [Card]

    @StateObject private var speech = SpeechService()
    @State private var turns: [ChatTurn] = []
    @State private var input = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var exchanges = 0
    @State private var summary: SessionSummary?
    @State private var levelBefore = 1
    @FocusState private var inputFocused: Bool

    private var known: [String] {
        cards.prefix(40).map { "\($0.romaji) = \($0.translationIT)" }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    intro
                    ForEach(turns) { turn in
                        bubble(turn)
                    }
                    if isLoading {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Momo sta pensando…")
                                .font(.footnote)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                        .padding(12)
                    }
                }
                .padding(20)
            }
            .safeAreaInset(edge: .bottom) {
                composer
            }
            .onChange(of: turns.count) {
                if let last = turns.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
        .navigationTitle("Momo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Concludi") {
                    summary = ProgressionRules.makeSummary(activity: .chat, levelBefore: levelBefore, correct: 0, total: 0)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Chiudi") { dismiss() }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .alert("Chiacchierata", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Va bene", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .onAppear {
            levelBefore = ProgressionRules.visibleLevel(profileLevel: AbilityEngine.shared.profile.level, highest: ProgressionStore.highestLevel())
        }
        .sheet(item: $summary) { value in
            SessionCompletionView(summary: value, onClose: { summary = nil })
                .padding(20)
                .presentationDetents([.medium])
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Momo", systemImage: "bubble.left.and.bubble.right")
                .font(.headline)
                .foregroundStyle(KotobaTheme.action)
            Text("Parla con me come vuoi: anche sbagliato va bene. Ti ripeto la frase intera e ti insegno un pezzo alla volta.")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(KotobaTheme.border, lineWidth: 1)
        }
    }

    private func bubble(_ turn: ChatTurn) -> some View {
        VStack(alignment: turn.role == .user ? .trailing : .leading, spacing: 6) {
            Text(turn.text)
                .font(turn.role == .user ? .body : .body.weight(.medium))
                .foregroundStyle(turn.role == .user ? KotobaTheme.primaryText : KotobaTheme.secondaryText)
                .padding(12)
                .background(
                    turn.role == .user ? KotobaTheme.surface : KotobaTheme.surface.opacity(0.7),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .frame(maxWidth: .infinity, alignment: turn.role == .user ? .trailing : .leading)

            if turn.role == .assistant {
                if let romaji = turn.romaji {
                    Text(romaji)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                }
                if let kana = turn.kana, let italian = turn.italian {
                    Text(kana)
                        .font(.subheadline)
                        .foregroundStyle(KotobaTheme.secondaryText)
                    Text(italian)
                        .font(.subheadline)
                        .foregroundStyle(KotobaTheme.secondaryText)
                    Button {
                        speech.speak(kana: kana)
                    } label: {
                        Label("Ascolta", systemImage: "play.circle")
                    }
                    .buttonStyle(.glass)
                    .tint(KotobaTheme.action)
                    if let newPiece = turn.newPiece, !newPiece.isEmpty {
                        Label("Oggi: \(newPiece)", systemImage: "sparkles")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.action)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .id(turn.id)
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 8) {
            if exchanges >= 5 {
                Text("Per oggi basta così. Ci siamo parlati cinque volte.")
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
            } else {
                HStack(spacing: 10) {
                    VoiceInputButton(text: $input, compact: true)
                    TextField("Scrivi o parla…", text: $input, axis: .vertical)
                        .lineLimit(1...3)
                        .focused($inputFocused)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .foregroundStyle(KotobaTheme.primaryText)
                    Button {
                        Task { await send() }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                    }
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
                    .accessibilityLabel("Invia")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private func send() async {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isLoading, exchanges < 5 else { return }
        input = ""
        inputFocused = false
        turns.append(ChatTurn(role: .user, text: text))
        isLoading = true
        defer { isLoading = false }

        do {
            let reply = try await ChatClient.reply(history: turns, known: known)
            turns.append(
                ChatTurn(
                    role: .assistant,
                    text: reply.romaji,
                    kana: reply.kana,
                    romaji: reply.romaji,
                    italian: reply.italiano,
                    newPiece: reply.pezzoNuovo
                )
            )
            exchanges += 1
            speech.speak(kana: reply.kana)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
