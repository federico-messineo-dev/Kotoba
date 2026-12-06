import SwiftData
import SwiftUI

// Prova iniziale: 40 espressioni dal Banco, audio e due risposte semplici.
// Non è un esame e non dà punteggi: serve solo a calibrare il Banco.
struct PlacementTestView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var speech = SpeechService()

    private let expressions = Array(BancoStore.all.prefix(40))
    @State private var index = 0
    @State private var knownCount = 0
    @State private var finished = false
    @State private var levelBefore = 1
    @State private var summary: SessionSummary?

    private var current: BancoExpression? {
        expressions.indices.contains(index) ? expressions[index] : nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let summary {
                    SessionCompletionView(
                        summary: summary,
                        onRepeat: { dismiss() },
                        onClose: { dismiss() }
                    )
                } else if finished {
                    finishedView
                } else if let current {
                    ProgressView(value: Double(index), total: Double(max(1, expressions.count)))
                        .tint(KotobaTheme.action)

                    Text("\(index + 1) di \(expressions.count)")
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.secondaryText)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(current.romaji)
                            .font(.largeTitle.weight(.semibold))
                            .foregroundStyle(KotobaTheme.primaryText)
                        Text(current.kana)
                            .font(.title3)
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Text(current.significato)
                            .font(.body)
                            .foregroundStyle(KotobaTheme.primaryText)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(KotobaTheme.border, lineWidth: 1)
                    }

                    Button {
                        speech.speak(kana: current.kana)
                    } label: {
                        Label("Ascolta", systemImage: "play.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)

                    HStack(spacing: 12) {
                        Button {
                            record(current, known: true)
                        } label: {
                            Label("La riconosco", systemImage: "checkmark")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                        .tint(KotobaTheme.correct)

                        Button {
                            record(current, known: false)
                        } label: {
                            Label("Non ancora", systemImage: "leaf")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                        .tint(KotobaTheme.secondaryText)
                    }

                    Button("Salta questa") {
                        advance()
                    }
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(24)
        }
        .navigationTitle("Prova iniziale")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Chiudi") { dismiss() }
            }
        }
        .onAppear {
            levelBefore = ProgressionRules.visibleLevel(profileLevel: AbilityEngine.shared.profile.level, highest: ProgressionStore.highestLevel())
            speakCurrent()
        }
        .onChange(of: index) { speakCurrent() }
    }

    private var finishedView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "leaf.fill")
                .font(.largeTitle)
                .foregroundStyle(KotobaTheme.action)
            Text("Fatto.")
                .font(.title2.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Hai riconosciuto \(knownCount) espressioni su \(expressions.count). Da qui parto con il Banco, senza fretta.")
                .font(.body)
                .foregroundStyle(KotobaTheme.secondaryText)
            Button("Torna a Oggi") { dismiss() }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)
        }
        .padding(20)
    }

    private func record(_ expression: BancoExpression, known: Bool) {
        if known { knownCount += 1 }
        let descriptor = FetchDescriptor<BancoProgress>()
        let all = (try? modelContext.fetch(descriptor)) ?? []
        if let existing = all.first(where: { $0.chiave == expression.romaji }) {
            existing.itemState = known ? .known : .toLearn
            existing.ultimaVolta = .now
        } else {
            modelContext.insert(
                BancoProgress(
                    chiave: expression.romaji,
                    stato: known ? .known : .toLearn,
                    ultimaVolta: .now
                )
            )
        }
        try? modelContext.save()
        advance()
    }

    private func advance() {
        if index + 1 < expressions.count {
            index += 1
        } else {
            finished = true
            summary = ProgressionRules.makeSummary(
                activity: .placement,
                levelBefore: levelBefore,
                correct: knownCount,
                total: expressions.count
            )
            speech.stop()
        }
    }

    private func speakCurrent() {
        guard !finished, let current else { return }
        speech.speak(kana: current.kana)
    }
}
