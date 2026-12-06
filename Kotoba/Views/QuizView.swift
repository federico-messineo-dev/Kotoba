import SwiftData
import SwiftUI

struct QuizView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \QuizAnswer.data, order: .reverse) private var answers: [QuizAnswer]

    @StateObject private var speech = SpeechService()
    @State private var questions: [QuizQuestion] = []
    @State private var index = 0
    @State private var selectedID: UUID?
    @State private var feedback: Bool?
    @State private var results: [Bool] = []
    @State private var finished = false
    @State private var errorMessage: String?
    @State private var level = QuizLevel.current
    @State private var levelBefore = 1
    @State private var startedAt = Date.now
    @State private var sessionSummary: SessionSummary?

    private var current: QuizQuestion? {
        questions.indices.contains(index) ? questions[index] : nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if finished {
                        summary
                    } else if let current {
                        question(current)
                    } else if let errorMessage {
                        ContentUnavailableView(
                            "Quiz non disponibile",
                            systemImage: "bolt.slash",
                            description: Text(errorMessage)
                        )
                    } else {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.top, 80)
                    }
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(KotobaBackground())
            .navigationTitle("Quiz lampo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        KotobaHaptics.play(.light)
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Chiudi")
                }
            }
            .task { start() }
            .onChange(of: answers.count) { _, _ in
                level = QuizLevel.recompute(from: answers)
            }
        }
    }

    private func question(_ question: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Domanda \(index + 1) di \(questions.count)")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Spacer()
                Text("Livello \(level)")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(question.prompt)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
                if let subtitle = question.subtitle {
                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
                Button {
                    KotobaHaptics.play(.light)
                    speech.speak(kana: question.kana)
                } label: {
                    Label("Ascolta", systemImage: "speaker.wave.2")
                }
                .buttonStyle(.glass)
            }

            VStack(spacing: 10) {
                ForEach(question.options) { option in
                    optionButton(option, question: question)
                }
            }

            if feedback == nil {
                Button("La so già") {
                    KotobaHaptics.play(.light)
                    QuizEngine.markKnown(chiave: question.chiave, context: modelContext)
                    results.append(true)
                    advance()
                }
                .font(.footnote)
                .foregroundStyle(KotobaTheme.secondaryText)
                .frame(maxWidth: .infinity)
            }

            if let feedback {
                HStack(spacing: 10) {
                    Image(systemName: feedback ? "checkmark.circle.fill" : "circle.lefthalf.filled")
                        .foregroundStyle(feedback ? KotobaTheme.correct : KotobaTheme.action)
                    Text(feedback ? "Giusto. Piano piano." : "Va bene: la rivedremo insieme.")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Spacer()
                }
                .padding(14)
                .background((feedback ? KotobaTheme.correct : KotobaTheme.action).opacity(0.12), in: RoundedRectangle(cornerRadius: 16))

                Button {
                    KotobaHaptics.play(.medium)
                    advance()
                } label: {
                    Label("Continua", systemImage: "arrow.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: feedback)
    }

    private func optionButton(_ option: QuizOption, question: QuizQuestion) -> some View {
        Button {
            guard feedback == nil else { return }
            selectedID = option.id
            let correct = option.isCorrect
            KotobaHaptics.play(correct ? .success : .warning)
            feedback = correct
            results.append(correct)
            QuizEngine.record(question: question, option: option, context: modelContext)
            AbilityEngine.shared.recordRecognition(score: correct ? 0.85 : 0.35, difficulty: 25)
        } label: {
            HStack(spacing: 12) {
                Text(option.text)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(KotobaTheme.primaryText)
                Spacer()
                if feedback != nil {
                    if option.isCorrect {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(KotobaTheme.correct)
                    } else if selectedID == option.id {
                        Image(systemName: "circle.lefthalf.filled")
                            .foregroundStyle(KotobaTheme.action)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        option.isCorrect && feedback != nil
                            ? KotobaTheme.correct.opacity(0.7)
                            : (selectedID == option.id && feedback == nil ? KotobaTheme.action : KotobaTheme.border),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(feedback != nil)
    }

    private var summary: some View {
        Group {
            if let sessionSummary {
                SessionCompletionView(
                    summary: sessionSummary,
                    onRepeat: { start() },
                    onNextLevel: { _ in start(challenge: true) },
                    onClose: { dismiss() }
                )
            } else {
                Color.clear
            }
        }
    }

    private var visibleLevel: Int {
        ProgressionRules.visibleLevel(
            profileLevel: AbilityEngine.shared.profile.level,
            highest: ProgressionStore.highestLevel()
        )
    }

    private func start(challenge: Bool = false) {
        let visible = visibleLevel
        levelBefore = visible
        let quizLevel = QuizLevel.recompute(from: answers)
        let target = challenge ? min(5, visible + 1) : min(5, max(quizLevel, visible))
        level = max(1, target)
        let plan = ProgressionRules.plan(for: .quiz, level: level, cardCount: questions.count)
        let made = QuizEngine.make(
            banco: BancoStore.all,
            count: plan.itemLimit,
            level: level
        )
        if made.isEmpty {
            errorMessage = "Servono almeno quattro espressioni del Banco. Riprova dopo aver introdotto qualche carta."
        } else {
            questions = made
            index = 0
            selectedID = nil
            feedback = nil
            results = []
            finished = false
            errorMessage = nil
            startedAt = .now
            sessionSummary = nil
        }
    }

    private func finishSession() {
        guard !questions.isEmpty else { return }
        let profile = AbilityEngine.shared.profile
        let after = ProgressionRules.visibleLevel(
            profileLevel: profile.level,
            highest: ProgressionStore.highestLevel()
        )
        ProgressionStore.record(after)
        sessionSummary = ProgressionRules.summary(
            activity: .quiz,
            levelBefore: levelBefore,
            levelAfter: after,
            correct: results.filter { $0 }.count,
            total: results.count,
            newItems: 0,
            duration: Date.now.timeIntervalSince(startedAt),
            canLevelUp: AbilityEngine.shared.isReadyForChallenge,
            weakest: profile.weakest?.name
        )
        finished = true
    }

    private func advance() {
        feedback = nil
        selectedID = nil
        if index + 1 >= questions.count {
            finishSession()
        } else {
            index += 1
        }
    }
}
