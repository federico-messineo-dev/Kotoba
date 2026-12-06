import SwiftData
import SwiftUI

// Storie da bambino: una al giorno, 5-6 righe, audio e traduzione.
struct StoryView: View {
    @Query private var cards: [Card]
    @StateObject private var speech = SpeechService()
    @State private var story: Story?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showTranslation = false
    @State private var currentLine = 0
    @State private var summary: SessionSummary?
    @State private var levelBefore = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if isLoading {
                    ProgressView("Preparo una storia...")
                        .tint(KotobaTheme.action)
                } else if let story {
                    Text(story.titolo)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)

                    ForEach(Array(story.righe.enumerated()), id: \.element.id) { index, line in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(line.romaji)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(KotobaTheme.primaryText)
                                .onTapGesture {
                                    speech.speak(kana: line.kana)
                                    currentLine = index
                                }
                            if showTranslation {
                                Text(line.kana)
                                    .font(.subheadline)
                                    .foregroundStyle(KotobaTheme.secondaryText)
                                Text(line.italiano)
                                    .font(.subheadline)
                                    .foregroundStyle(KotobaTheme.secondaryText)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }

                    HStack(spacing: 10) {
                        Button {
                            speech.speak(kana: story.righe[max(0, min(currentLine, story.righe.count - 1))].kana)
                        } label: {
                            Label("Ascolta", systemImage: "play.circle.fill")
                        }
                        .buttonStyle(.glassProminent)
                        .tint(KotobaTheme.action)

                        Button(showTranslation ? "Nascondi" : "Traduzione") {
                            showTranslation.toggle()
                        }
                        .buttonStyle(.glass)
                        .tint(KotobaTheme.action)
                    }

                    Button("Nuova storia") {
                        Task { await generate() }
                    }
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .frame(maxWidth: .infinity)
                } else {
                    Text("Non c'è ancora una storia. Con qualche carta salvata posso prepararne una semplice.")
                        .font(.subheadline)
                        .foregroundStyle(KotobaTheme.secondaryText)
                    Button("Prepara una storia") {
                        Task { await generate() }
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.review)
                }
            }
            .padding(24)
        }
        .navigationTitle("Storie")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Concludi") {
                    summary = ProgressionRules.makeSummary(activity: .story, levelBefore: levelBefore, correct: 0, total: 0)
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
        .onAppear {
            story = StoryService.last()
        }
        .onDisappear { speech.stop() }
    }

    private func generate() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            story = try await StoryService.generate(from: cards)
            currentLine = 0
        } catch {
            errorMessage = "Non riesco a preparare la storia ora. Riprova tra poco."
        }
    }
}
