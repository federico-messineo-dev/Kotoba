import SwiftData
import SwiftUI

// Radio personale: pochi minuti di solo audio, frase, pausa, significato.
struct RadioView: View {
    @Query private var cards: [Card]
    @StateObject private var speech = SpeechService()
    @State private var isPlaying = false
    @State private var currentIndex = 0
    @State private var task: Task<Void, Never>?
    @State private var summary: SessionSummary?
    @State private var levelBefore = 1

    private var queue: [Card] {
        cards
            .filter(\.isIntroduced)
            .sorted { ($0.recognitionNextReview ?? .distantFuture) < ($1.recognitionNextReview ?? .distantFuture) }
            .prefix(12)
            .map { $0 }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Metti le cuffie. Ascolta la frase, lascia una pausa per ripeterla, poi senti il significato.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)

                if queue.isEmpty {
                    Text("Non ci sono ancora carte introdotte. Introduci una carta da Oggi.")
                        .font(.subheadline)
                        .foregroundStyle(KotobaTheme.secondaryText)
                } else {
                    Text(queue.indices.contains(currentIndex) ? queue[currentIndex].romaji : "")
                        .font(.largeTitle.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Text(queue.indices.contains(currentIndex) ? queue[currentIndex].translationIT : "")
                        .font(.body)
                        .foregroundStyle(KotobaTheme.secondaryText)
                        .opacity(isPlaying ? 0.35 : 1)

                    Button {
                        isPlaying ? stop() : play()
                    } label: {
                        Label(isPlaying ? "Ferma" : "Inizia la radio", systemImage: isPlaying ? "stop.circle.fill" : "play.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)

                    Text("\(queue.count) carte in coda · circa 3 minuti")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
            }
            .padding(24)
        }
        .navigationTitle("Radio")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Concludi") {
                    summary = ProgressionRules.makeSummary(activity: .radio, levelBefore: levelBefore, correct: 0, total: 0)
                }
            }
        }
        .onAppear {
            levelBefore = ProgressionRules.visibleLevel(profileLevel: AbilityEngine.shared.profile.level, highest: ProgressionStore.highestLevel())
        }
        .sheet(item: $summary) { value in
            SessionCompletionView(summary: value, onClose: { summary = nil })
                .padding(20)
                .presentationDetents([.medium])
        }
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { stop() }
    }

    private func play() {
        guard !queue.isEmpty else { return }
        isPlaying = true
        currentIndex = 0
        task?.cancel()
        task = Task { @MainActor in
            while isPlaying && currentIndex < queue.count {
                let card = queue[currentIndex]
                speech.speak(kana: card.kana)
                try? await Task.sleep(for: .seconds(4))
                speech.stop()
                try? await Task.sleep(for: .seconds(1.5))
                if isPlaying { currentIndex += 1 }
            }
            isPlaying = false
        }
    }

    private func stop() {
        isPlaying = false
        task?.cancel()
        task = nil
        speech.stop()
    }
}
