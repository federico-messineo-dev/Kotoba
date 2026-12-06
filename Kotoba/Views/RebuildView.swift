import SwiftUI
import SwiftData

// "Frasi da ricomporre": i pezzi sono i segmenti di una carta reale, mescolati.
// Non inventa nulla e non salva nulla; serve solo a sentire l'ordine con le proprie frasi.
struct RebuildView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Card.createdAt) private var cards: [Card]
    @StateObject private var store = RebuildStore()
    @StateObject private var speech = SpeechService()
    @State private var selected: [String] = []
    @State private var used = Set<Int>()
    @State private var feedback: Feedback?
    @State private var served = 0
    @State private var correct = 0
    @State private var levelBefore = 1
    @State private var startedAt = Date.now
    @State private var summary: SessionSummary?
    @State private var planLimit = 4

    private let showsCloseButton: Bool

    init(showsCloseButton: Bool = false) {
        self.showsCloseButton = showsCloseButton
    }

    private enum Feedback: Equatable {
        case correct
        case almost
    }

    var body: some View {
        ZStack {
            KotobaBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if let summary {
                        SessionCompletionView(
                            summary: summary,
                            onRepeat: { replay() },
                            onNextLevel: { _ in replay() },
                            onClose: { dismiss() }
                        )
                    } else {
                        header
                        if let drill = store.current {
                            exercise(drill)
                        } else {
                            emptyState
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("Frasi da ricomporre")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsCloseButton {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                        .foregroundStyle(KotobaTheme.action)
                }
            }
        }
        .onAppear {
            levelBefore = ProgressionRules.visibleLevel(profileLevel: AbilityEngine.shared.profile.level, highest: ProgressionStore.highestLevel())
            planLimit = ProgressionRules.plan(for: .rebuild, level: levelBefore, cardCount: cards.count).itemLimit
            if served == 0 { startedAt = .now }
            store.reload(cards: cards)
        }
        .sensoryFeedback(.selection, trigger: selected.count)
        .sensoryFeedback(.success, trigger: feedback == .correct)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                KotobaSeal(size: 30)
                Text("Frasi da ricomporre")
                    .font(.system(.title2, design: .serif, weight: .semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
                Spacer()
                Text(store.progressLabel)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            Text("Rimetti i pezzi nell'ordine in cui li hai sentiti. Sono parole tue: niente da imparare a memoria.")
                .font(.callout)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func exercise(_ drill: RebuildDrill) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(drill.italian)
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button {
                    speech.speak(kana: drill.kana)
                } label: {
                    Label("Ascolta", systemImage: speech.isSpeaking ? "speaker.wave.2.fill" : "speaker.wave.2")
                        .font(.caption)
                }
                .foregroundStyle(KotobaTheme.action)

                Text("La tua frase")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }

            selectedRow(drill)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 10)], spacing: 10) {
                ForEach(Array(drill.shuffled.enumerated()), id: \.offset) { index, piece in
                    Button {
                        guard feedback != .correct, !used.contains(index) else { return }
                        selected.append(piece)
                        used.insert(index)
                    } label: {
                        Text(piece)
                            .font(.system(.body, design: .default, weight: .medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                            .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(KotobaTheme.border, lineWidth: 1)
                            }
                            .foregroundStyle(KotobaTheme.primaryText)
                    }
                    .buttonStyle(KotobaPressStyle())
                    .opacity(used.contains(index) ? 0.35 : 1)
                    .disabled(used.contains(index) || feedback == .correct)
                }
            }

            Button {
                check(drill)
            } label: {
                Text("Controlla")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
            .disabled(selected.count != drill.answer.count)
            .opacity(selected.count == drill.answer.count ? 1 : 0.55)

            if let feedback {
                feedbackView(feedback, drill: drill)
            }
        }
        .padding(18)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(KotobaTheme.border, lineWidth: 1)
        }
    }

    @ViewBuilder
    private func selectedRow(_ drill: RebuildDrill) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Il tuo ordine", systemImage: "rectangle.3.group")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Spacer()
                if !selected.isEmpty {
                    Button("Svuota") {
                        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                            selected = []
                            used = []
                            feedback = nil
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
                }
            }

            HStack(spacing: 8) {
                if selected.isEmpty {
                    Text("Tocca i pezzi qui sotto, uno alla volta.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                } else {
                    ForEach(Array(selected.enumerated()), id: \.offset) { _, piece in
                        Text(piece)
                            .font(.system(.body, design: .default, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(KotobaTheme.action.opacity(0.12), in: Capsule())
                            .foregroundStyle(KotobaTheme.primaryText)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(KotobaTheme.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func feedbackView(_ feedback: Feedback, drill: RebuildDrill) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(
                feedback == .correct ? "Perfetto: l'ordine è questo." : "Quasi. L'ordine giusto è questo.",
                systemImage: feedback == .correct ? "checkmark.circle" : "circle.lefthalf.filled"
            )
            .font(.callout.weight(.semibold))
            .foregroundStyle(feedback == .correct ? KotobaTheme.correct : KotobaTheme.action)

            Text(drill.answer.joined(separator: "  ·  "))
                .font(.system(.body, design: .serif))
                .foregroundStyle(KotobaTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: feedback)

            HStack(spacing: 12) {
                if feedback == .correct {
                    Button("Un'altra") {
                        advance()
                    }
                    .buttonStyle(.glass)
                } else {
                    Button("Riprova") {
                        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                            selected = []
                            used = []
                            self.feedback = nil
                        }
                    }
                    .buttonStyle(.glass)
                }
                Button("La frase") {
                    speech.speak(kana: drill.kana)
                }
                .buttonStyle(.glass)
            }
        }
        .padding(14)
        .background(KotobaTheme.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ti servono almeno due carte con i pezzi.")
                .font(.system(.title3, design: .serif, weight: .semibold))
            Text("Cattura una frase, falla spiegare e torna qui: i pezzi arrivano dalle tue carte.")
                .font(.callout)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func check(_ drill: RebuildDrill) {
        let ok = store.check(selected, for: drill)
        feedback = ok ? .correct : .almost
        if ok { correct += 1 }
    }

    private func advance() {
        served += 1
        if served >= planLimit {
            finish()
        } else {
            store.next()
        }
        selected = []
        used = []
        feedback = nil
    }

    private func finish() {
        summary = ProgressionRules.makeSummary(
            activity: .rebuild,
            levelBefore: levelBefore,
            correct: correct,
            total: max(1, served),
            duration: Date.now.timeIntervalSince(startedAt)
        )
    }

    private func replay() {
        served = 0
        correct = 0
        summary = nil
        startedAt = .now
        store.reload(cards: cards)
        selected = []
        used = []
        feedback = nil
    }
}

#Preview {
    NavigationStack {
        RebuildView(showsCloseButton: true)
    }
    .modelContainer(for: Card.self, inMemory: true)
}
