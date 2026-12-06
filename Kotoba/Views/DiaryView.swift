import SwiftData
import SwiftUI

// Una frase al giorno su di me: scrivo grezzo, l'app la ripete corretta.
struct DiaryView: View {
    @Query private var cards: [Card]
    @StateObject private var speech = SpeechService()
    @State private var text = ""
    @State private var correction: DiaryCorrection?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var entries: [DiaryEntry] = []
    @State private var summary: SessionSummary?
    @State private var levelBefore = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Com'è andata oggi? Scrivi anche in modo grezzo, come ti viene.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)

                TextEditor(text: $text)
                    .frame(minHeight: 90)
                    .padding(10)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(KotobaTheme.border, lineWidth: 1)
                    }

                Button {
                    Task { await correct() }
                } label: {
                    if isLoading {
                        ProgressView()
                    } else {
                        Label("Correggi", systemImage: "checkmark.bubble")
                    }
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)

                if let correction {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(correction.fraseRomaji)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(KotobaTheme.primaryText)
                        Text(correction.fraseKana)
                            .font(.subheadline)
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Text(correction.fraseItaliana)
                            .font(.subheadline)
                            .foregroundStyle(KotobaTheme.primaryText)
                        if !correction.pezzoNuovo.isEmpty {
                            Text("Un pezzo in più: \(correction.pezzoNuovo)")
                                .font(.footnote)
                                .foregroundStyle(KotobaTheme.action)
                        }
                        Button {
                            speech.speak(kana: correction.fraseKana)
                        } label: {
                            Label("Ascolta", systemImage: "play.circle")
                        }
                        .buttonStyle(.glass)
                        .tint(KotobaTheme.action)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.review)
                }

                if !entries.isEmpty {
                    Text("I tuoi giorni")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(KotobaTheme.secondaryText)
                    ForEach(entries.prefix(10)) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.correzione.fraseRomaji)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(KotobaTheme.primaryText)
                            Text(entry.testo)
                                .font(.caption)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                    }
                }
            }
            .padding(24)
        }
        .navigationTitle("Diario")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Concludi") {
                    summary = ProgressionRules.makeSummary(activity: .diary, levelBefore: levelBefore, correct: 0, total: 0)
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
        .onAppear { entries = DiaryService.entries() }
    }

    private func correct() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let result = try await DiaryService.correct(text: text, cards: cards)
            correction = result
            DiaryService.add(DiaryEntry(id: UUID(), data: .now, testo: text, correzione: result))
            entries = DiaryService.entries()
            speech.speak(kana: result.fraseKana)
        } catch {
            errorMessage = "Non riesco a correggere ora. Riprova tra poco."
        }
    }
}
