import SwiftUI
import SwiftData

// «Dillo»: vedi la traduzione, dici la frase ad alta voce (o la scrivi),
// poi confronti. Non è un esame: è il ponte fra capire e parlare.
struct DilloView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var allCards: [Card]
    @StateObject private var speech = SpeechService()

    @State private var session: [Card] = []
    @State private var index = 0
    @State private var input = ""
    @State private var match: RecallMatch?
    @State private var revealed = false
    @State private var errorMessage: String?
    @State private var voiceReset = 0
    @State private var finished = false
    @State private var levelBefore = 1
    @State private var correct = 0
    @State private var startedAt = Date.now
    @State private var summary: SessionSummary?

    private var allIntroduced: [Card] {
        allCards.filter { $0.isIntroduced && !$0.isSuspended && !$0.romaji.isEmpty }
    }

    private var cards: [Card] { session }

    private var visibleLevel: Int {
        ProgressionRules.visibleLevel(
            profileLevel: AbilityEngine.shared.profile.level,
            highest: ProgressionStore.highestLevel()
        )
    }

    private var current: Card? {
        guard !cards.isEmpty else { return nil }
        return cards[min(index, cards.count - 1)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Guarda il significato, poi dillo ad alta voce. Puoi anche scriverlo: la voce iOS trascrive.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                if finished {
                    finishedView
                } else if let card = current {
                    prompt(card)
                    if revealed {
                        result(card)
                    }
                } else {
                    ContentUnavailableView(
                        "Nessuna carta pronta",
                        systemImage: "speaker.wave.2",
                        description: Text("Introduci una carta con audio da Oggi.")
                    )
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.review)
                }
            }
            .padding(24)
        }
        .background(KotobaTheme.background.ignoresSafeArea())
        .navigationTitle("Dillo")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if session.isEmpty { startSession() }
        }
        .onDisappear { speech.stop() }
    }

    private func prompt(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(index + 1) di \(cards.count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(KotobaTheme.secondaryText)
            Text(card.translationIT)
                .font(.system(.title2, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            if !card.context.isEmpty {
                Text(card.context)
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            Text("Come lo diresti?")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)

            HStack(spacing: 10) {
                TextField("Scrivi in romaji o kana…", text: $input, axis: .vertical)
                    .lineLimit(1...3)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(KotobaTheme.border, lineWidth: 1))
                VoiceInputButton(text: $input, compact: true, resetToken: voiceReset)
            }

            Button("Verifica") {
                check(card)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
            .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Text("Se non ti viene, va bene: ascolta la soluzione e riprova domani.")
                .font(.caption)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(KotobaTheme.border, lineWidth: 1))
    }

    private func result(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: (match?.understood ?? false) ? "checkmark.circle.fill" : "circle.lefthalf.filled")
                    .foregroundStyle((match?.understood ?? false) ? KotobaTheme.correct : KotobaTheme.action)
                Text((match?.understood ?? false) ? "Ti ho capito. Piano piano." : "Quasi. Riascolta e riprova.")
                    .font(.headline)
                    .foregroundStyle(KotobaTheme.primaryText)
            }
            Text(card.romaji)
                .font(.system(.title2, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text(card.kana)
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
            if let match, !match.understood, !match.missing.isEmpty {
                Text("Mancava: \(match.missing.joined(separator: ", "))")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            HStack(spacing: 12) {
                Button {
                    speech.speak(kana: card.kana)
                } label: {
                    Label("Ascolta", systemImage: "speaker.wave.2.fill")
                }
                .buttonStyle(.glass)
                .tint(KotobaTheme.action)
                Button("Prossima") {
                    next()
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(KotobaTheme.border, lineWidth: 1))
    }

    private func check(_ card: Card) {
        let result = RecallMatcher.match(
            expectedRomaji: card.romaji,
            expectedKana: card.kana,
            expectedKanji: card.kanji,
            spoken: input
        )
        match = result
        revealed = true
        if result.understood { correct += 1 }
        card.applyReview(axis: .production, correct: result.understood)
        AbilityEngine.shared.recordProduction(score: result.understood ? 0.85 : 0.35, difficulty: ItemDifficulty.card(card))
        do {
            try modelContext.save()
        } catch {
            errorMessage = "Non riesco a salvare il ripasso."
        }
    }

    private func next() {
        guard !cards.isEmpty else { return }
        voiceReset += 1
        input = ""
        match = nil
        revealed = false
        errorMessage = nil
        if index + 1 >= cards.count {
            finish()
        } else {
            index += 1
        }
    }

    private func startSession(at level: Int? = nil, harder: Bool = false) {
        let pool = allIntroduced
        guard !pool.isEmpty else {
            session = []
            return
        }
        let visible = visibleLevel
        levelBefore = visible
        let plan = ProgressionRules.plan(
            for: .dillo,
            level: level ?? visible,
            cardCount: pool.count
        )
        var ordered = pool
        if harder {
            ordered.sort { ItemDifficulty.card($0) > ItemDifficulty.card($1) }
        }
        session = Array(ordered.prefix(plan.itemLimit))
        voiceReset += 1
        index = 0
        input = ""
        match = nil
        revealed = false
        errorMessage = nil
        finished = false
        correct = 0
        startedAt = .now
        summary = nil
    }

    private func finish() {
        guard !cards.isEmpty else { return }
        let profile = AbilityEngine.shared.profile
        let after = ProgressionRules.visibleLevel(
            profileLevel: profile.level,
            highest: ProgressionStore.highestLevel()
        )
        ProgressionStore.record(after)
        summary = ProgressionRules.summary(
            activity: .dillo,
            levelBefore: levelBefore,
            levelAfter: after,
            correct: correct,
            total: cards.count,
            newItems: 0,
            duration: Date.now.timeIntervalSince(startedAt),
            canLevelUp: AbilityEngine.shared.isReadyForChallenge,
            weakest: profile.weakest?.name
        )
        finished = true
    }

    private var finishedView: some View {
        Group {
            if let summary {
                SessionCompletionView(
                    summary: summary,
                    onRepeat: { startSession() },
                    onNextLevel: { level in
                        startSession(at: level, harder: summary.outcome == .ready)
                    },
                    onClose: { dismiss() }
                )
            } else {
                SessionCompletionView(
                    summary: ProgressionRules.summary(
                        activity: .dillo,
                        levelBefore: levelBefore,
                        levelAfter: visibleLevel,
                        correct: correct,
                        total: cards.count,
                        duration: 0,
                        canLevelUp: false
                    ),
                    onRepeat: { startSession() },
                    onClose: { dismiss() }
                )
            }
        }
    }
}
