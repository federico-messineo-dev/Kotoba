import SwiftUI
import SwiftData

// Shadowing: ascolti una frase naturale e la ripeti. Nessun punteggio.
// Serve a rendere la voce meno straniera, non a memorizzare una definizione.
struct ShadowingView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var allCards: [Card]
    @StateObject private var speech = SpeechService()
    @State private var index = 0
    @State private var isPlaying = false
    @State private var errorMessage: String?
    @State private var levelBefore = 1
    @State private var startedAt = Date.now
    @State private var summary: SessionSummary?
    @State private var planLimit = 4

    private var cards: [Card] {
        allCards.filter { $0.isIntroduced && !$0.isSuspended && !$0.kana.isEmpty }
    }

    private var visibleCards: [Card] { Array(cards.prefix(planLimit)) }

    private var current: Card? {
        guard !visibleCards.isEmpty else { return nil }
        return visibleCards[min(index, visibleCards.count - 1)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let summary {
                    SessionCompletionView(
                        summary: summary,
                        onRepeat: { replay() },
                        onClose: { dismiss() }
                    )
                } else {
                Text("Ascolta una frase, poi ripetila ad alta voce. Non importa se la voce è perfetta: importa il ritmo.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                if let card = current {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("\(index + 1) di \(visibleCards.count)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Text(card.romaji)
                            .font(.system(.largeTitle, design: .default, weight: .semibold))
                            .foregroundStyle(KotobaTheme.primaryText)
                        Text(card.kana)
                            .font(.system(.title3, design: .default))
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Text(card.translationIT)
                            .font(.body)
                            .foregroundStyle(KotobaTheme.secondaryText)
                        HStack(spacing: 12) {
                            Button {
                                play(card)
                            } label: {
                                Label(isPlaying ? "Ripeti" : "Ascolta", systemImage: "speaker.wave.2.fill")
                            }
                            .buttonStyle(.glassProminent)
                            .tint(KotobaTheme.action)
                            Button("Prossima") {
                                next()
                            }
                            .buttonStyle(.glass)
                            .tint(KotobaTheme.action)
                        }
                        Text("Registrati pure con la voce: in questa funzione serve solo riascoltarti.")
                            .font(.caption)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(KotobaTheme.border, lineWidth: 1))
                } else {
                    ContentUnavailableView(
                        "Nessuna frase da ombreggiare",
                        systemImage: "waveform",
                        description: Text("Introduci almeno una carta con audio.")
                    )
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.review)
                }
                }
            }
            .padding(24)
        }
        .background(KotobaTheme.background.ignoresSafeArea())
        .navigationTitle("Ombreggiare")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            levelBefore = ProgressionRules.visibleLevel(profileLevel: AbilityEngine.shared.profile.level, highest: ProgressionStore.highestLevel())
            planLimit = ProgressionRules.plan(for: .shadowing, level: levelBefore, cardCount: cards.count).itemLimit
            if index == 0 { startedAt = .now }
        }
        .onDisappear { speech.stop() }
    }

    private func play(_ card: Card) {
        errorMessage = nil
        isPlaying = true
        speech.speak(kana: card.kana)
        AbilityEngine.shared.recordListening(score: 0.7, difficulty: ItemDifficulty.card(card))
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(6))
            isPlaying = false
        }
    }

    private func next() {
        guard !visibleCards.isEmpty else { return }
        if index + 1 >= visibleCards.count {
            finish()
        } else {
            index += 1
        }
        isPlaying = false
    }

    private func finish() {
        summary = ProgressionRules.makeSummary(
            activity: .shadowing,
            levelBefore: levelBefore,
            correct: visibleCards.count,
            total: visibleCards.count,
            duration: Date.now.timeIntervalSince(startedAt)
        )
    }

    private func replay() {
        index = 0
        summary = nil
        startedAt = .now
    }
}
