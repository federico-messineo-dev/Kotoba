import AVFoundation
import SwiftData
import SwiftUI

struct ReviewView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Card.createdAt) private var cards: [Card]

    @State private var items: [ReviewItem] = []
    @State private var index = 0
    @State private var feedback: ReviewFeedback?
    @State private var finished = false
    @State private var saveError: String?
    @State private var showingQuiz = false
    @State private var levelBefore = 1
    @State private var correctCount = 0
    @State private var startedAt = Date.now
    @State private var summary: SessionSummary?

    @StateObject private var speech = SpeechService()

    private var introducedCards: [Card] { cards.filter(\.isIntroduced) }
    private var currentItem: ReviewItem? { items.indices.contains(index) ? items[index] : nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    SectionBanner(
                        title: "Il ripasso di oggi",
                        subtitle: "Prima prova a ricordare, poi guarda la soluzione.",
                        systemImage: "arrow.triangle.2.circlepath",
                        tone: .lavender
                    )
                    if cards.isEmpty {
                        emptyView
                    } else if introducedCards.isEmpty {
                        notIntroducedView
                    } else if items.isEmpty {
                        startView
                    } else if finished {
                        summaryView
                    } else if let item = currentItem {
                        sessionContent(item: item)
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: index)
                .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: feedback)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(KotobaBackground())
            .navigationTitle("Ripasso")
            .sheet(isPresented: $showingQuiz) {
                QuizView()
            }
        }
    }

    private var emptyView: some View {
        ContentUnavailableView(
            "Nessuna carta",
            systemImage: "square.stack.3d.up",
            description: Text("Cattura una frase per iniziare il ripasso.")
        )
        .padding(.top, 80)
    }

    private var notIntroducedView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "sunrise")
                .font(.title)
                .foregroundStyle(KotobaTheme.action)
            Text("Prima introduci una carta")
                .font(.title2.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Apri Oggi, guarda la frase del giorno con l'audio e introducila. Poi torna qui per il ripasso.")
                .font(.body)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(24)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(KotobaTheme.border, lineWidth: 1)
        }
        .padding(.top, 40)
    }

    private var startView: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Sessione breve")
                .font(.title.weight(.bold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Circa due minuti, massimo \(ReviewSession.maxItems) carte. Le modalità disponibili dipendono da quante carte hai.")
                .font(.body)
                .foregroundStyle(KotobaTheme.secondaryText)

            VStack(alignment: .leading, spacing: 10) {
                ForEach(ReviewMode.allCases) { mode in
                    HStack(spacing: 10) {
                        Image(systemName: availableModes.contains(mode) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(availableModes.contains(mode) ? KotobaTheme.correct : KotobaTheme.secondaryText)
                        Text(mode.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(availableModes.contains(mode) ? KotobaTheme.primaryText : KotobaTheme.secondaryText)
                        Spacer()
                        Text(availableModes.contains(mode) ? "Attiva" : "Non disponibile")
                            .font(.caption)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                }
            }
            .padding(18)
            .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(KotobaTheme.border, lineWidth: 1)
            }

            Button {
                startSession()
            } label: {
                Label("Inizia sessione", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
            .disabled(introducedCards.isEmpty)

            HStack(spacing: 10) {
                Button {
                    showingQuiz = true
                } label: {
                    Label("Quiz lampo", systemImage: "bolt")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)

                NavigationLink {
                    SentenceView()
                } label: {
                    Label("Costruisci una frase", systemImage: "square.and.pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)

                NavigationLink {
                    DilloView()
                } label: {
                    Label("Dillo", systemImage: "mic")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
            }

            Text("\(introducedCards.count) carte introdotte · \(dueCount) in scadenza")
                .font(.footnote)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(.top, 40)
    }

    private var summaryView: some View {
        Group {
            if let summary {
                SessionCompletionView(
                    summary: summary,
                    onRepeat: { startSession() },
                    onNextLevel: { level in startSession(at: level, challenge: true) },
                    onClose: { dismiss() }
                )
                .padding(.top, 12)
            } else {
                Color.clear
            }
        }
    }

    @ViewBuilder
    private func sessionContent(item: ReviewItem) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Carta \(index + 1) di \(items.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Spacer()
                Text(item.mode.title)
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }

            ProgressView(value: Double(index), total: Double(max(items.count, 1)))
                .tint(KotobaTheme.action)
                .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: index)
                .accessibilityLabel("Avanzamento della sessione")

            switch item.mode {
            case .recognition:
                RecognitionReviewView(
                    card: item.card,
                    options: ReviewSession.recognitionOptions(for: item.card, among: cards),
                    speech: speech,
                    feedback: feedback,
                    onAnswer: { answer in
                        answerItem(correct: answer == item.card.translationIT)
                    }
                )
            case .productionSpeak:
                ProductionSpeakReviewView(
                    card: item.card,
                    speech: speech,
                    feedback: feedback,
                    onAnswer: { correct in answerItem(correct: correct) }
                )
            case .productionFill:
                ProductionFillReviewView(
                    card: item.card,
                    feedback: feedback,
                    onAnswer: { correct in answerItem(correct: correct) }
                )
            }

            if feedback != nil {
                ReviewFeedbackBanner(feedback: feedback!)
                    .transition(KotobaMotion.transition(reduceMotion: reduceMotion))
            }

            if let saveError {
                Text(saveError)
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.review)
            }

            if feedback != nil {
                Button("Continua") {
                    advance()
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)
                .frame(maxWidth: .infinity)
            }
        }
        .id(item.id)
        .transition(KotobaMotion.transition(reduceMotion: reduceMotion))
    }

    private var availableModes: [ReviewMode] {
        var modes: [ReviewMode] = []
        if cards.count >= 4 { modes.append(.recognition) }
        modes.append(.productionSpeak)
        if introducedCards.contains(where: { $0.makeFillInPrompt() != nil }) {
            modes.append(.productionFill)
        }
        return modes
    }

    private var dueCount: Int {
        introducedCards.filter {
            SRSEngine.isDue($0.recognitionNextReview) || SRSEngine.isDue($0.productionNextReview)
        }.count
    }

    private var visibleLevel: Int {
        ProgressionRules.visibleLevel(
            profileLevel: AbilityEngine.shared.profile.level,
            highest: ProgressionStore.highestLevel()
        )
    }

    private func startSession(at level: Int? = nil, challenge: Bool = false) {
        KotobaHaptics.play(.medium)
        speech.stop()
        let visible = visibleLevel
        levelBefore = visible
        let plan = ProgressionRules.plan(
            for: .review,
            level: level ?? visible,
            cardCount: cards.count
        )
        items = ReviewSession.make(
            cards: cards,
            limit: plan.itemLimit,
            challenge: challenge
        )
        index = 0
        feedback = nil
        saveError = nil
        correctCount = 0
        startedAt = .now
        summary = nil
        finished = items.isEmpty
    }

    private func answerItem(correct: Bool) {
        guard feedback == nil, let item = currentItem else { return }
        speech.stop()
        item.card.applyReview(axis: item.axis, correct: correct)
        switch item.axis {
        case .recognition:
            AbilityEngine.shared.recordRecognition(score: correct ? 0.85 : 0.35, difficulty: ItemDifficulty.card(item.card))
        case .production:
            AbilityEngine.shared.recordProduction(score: correct ? 0.85 : 0.35, difficulty: ItemDifficulty.card(item.card))
        }
        do {
            try modelContext.save()
            saveError = nil
        } catch {
            saveError = "Non riesco a salvare il ripasso: \(error.localizedDescription)"
        }
        if correct { correctCount += 1 }
        KotobaHaptics.play(correct ? .success : .warning)
        feedback = correct ? .correct : .wrong
    }

    private func advance() {
        if index + 1 < items.count {
            index += 1
            feedback = nil
        } else {
            finishSession()
            feedback = nil
        }
    }

    private func finishSession() {
        guard !items.isEmpty else { return }
        let profile = AbilityEngine.shared.profile
        let after = ProgressionRules.visibleLevel(
            profileLevel: profile.level,
            highest: ProgressionStore.highestLevel()
        )
        ProgressionStore.record(after)
        summary = ProgressionRules.summary(
            activity: .review,
            levelBefore: levelBefore,
            levelAfter: after,
            correct: correctCount,
            total: items.count,
            newItems: 0,
            duration: Date.now.timeIntervalSince(startedAt),
            canLevelUp: AbilityEngine.shared.isReadyForChallenge,
            weakest: profile.weakest?.name
        )
        finished = true
    }
}

private struct RecognitionReviewView: View {
    let card: Card
    let options: [String]
    let speech: SpeechService
    let feedback: ReviewFeedback?
    let onAnswer: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showOptions = false
    @State private var hasPlayed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Ascolta e riconosci")
                .font(.title2.weight(.bold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Prima ascolta senza guardare le opzioni. Poi scegli il significato giusto.")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)

            Button {
                hasPlayed = true
                speech.speak(kana: card.kana)
            } label: {
                Label(hasPlayed ? "Riascolta" : "Ascolta", systemImage: "speaker.wave.2.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)

            if !showOptions {
                Button("Mostra opzioni") {
                    withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                        showOptions = true
                    }
                }
                .buttonStyle(.glass)
                .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 10) {
                    ForEach(options, id: \.self) { option in
                        Button {
                            onAnswer(option)
                        } label: {
                            HStack {
                                Text(option)
                                    .font(.body.weight(.medium))
                                    .multilineTextAlignment(.leading)
                                Spacer()
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.glass)
                        .disabled(feedback != nil)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

private struct ProductionSpeakReviewView: View {
    let card: Card
    let speech: SpeechService
    let feedback: ReviewFeedback?
    let onAnswer: (Bool) -> Void

    @AppStorage("showKana") private var showKana = true
    @AppStorage("showKanji") private var showKanji = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var recorder = AudioRecorder()
    @State private var player: AVAudioPlayer?
    @State private var showAnswer = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(card.translationIT)
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Dillo ad alta voce. Registrati, poi confronta con la frase.")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)

            HStack(spacing: 12) {
                Button {
                    if recorder.isRecording {
                        recorder.stop()
                    } else {
                        Task { await recorder.start() }
                    }
                } label: {
                    Label(recorder.isRecording ? "Ferma" : "Registra", systemImage: recorder.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(recorder.isRecording ? KotobaTheme.review : KotobaTheme.action)
                .disabled(feedback != nil)

                if let url = recorder.lastRecordingURL {
                    Button {
                        player = try? AVAudioPlayer(contentsOf: url)
                        player?.play()
                    } label: {
                        Image(systemName: "play.circle.fill")
                            .font(.title2)
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel("Riascolta la tua voce")
                }
            }

            if let error = recorder.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.review)
            }

            if !showAnswer {
                Button("Mostra la frase") {
                    withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                        showAnswer = true
                    }
                    speech.speak(kana: card.kana)
                }
                .buttonStyle(.glass)
                .frame(maxWidth: .infinity)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.romaji)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    if showKana {
                        Text(card.kana)
                            .font(.title3)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    if showKanji, !card.kanji.isEmpty {
                        Text(card.kanji)
                            .font(.title3)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(KotobaTheme.border, lineWidth: 1)
                }

                HStack(spacing: 12) {
                    Button("Ci sono andato") { onAnswer(true) }
                        .buttonStyle(.glassProminent)
                        .tint(KotobaTheme.correct)
                        .disabled(feedback != nil)
                    Button("No") { onAnswer(false) }
                        .buttonStyle(.glass)
                        .disabled(feedback != nil)
                }
            }
        }
    }
}

private struct ProductionFillReviewView: View {
    let card: Card
    let feedback: ReviewFeedback?
    let onAnswer: (Bool) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var answer = ""
    @State private var expected: String?
    @FocusState private var answerFocused: Bool

    private var prompt: FillInPrompt? { card.makeFillInPrompt() }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(card.translationIT)
                .font(.title2.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            if let prompt {
                Text("Completa il pezzo mancante in romaji o kana.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
                Text(prompt.maskedRomaji)
                    .font(.title3.monospaced())
                    .foregroundStyle(KotobaTheme.primaryText)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(KotobaTheme.border, lineWidth: 1)
                    }
                TextField("Scrivi il pezzo mancante", text: $answer)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .focused($answerFocused)
                    .submitLabel(.done)
                    .onSubmit { check(prompt) }
                    .padding(14)
                    .background(KotobaTheme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(KotobaTheme.border, lineWidth: 1)
                    }

                Button("Verifica") {
                    KotobaHaptics.play(.light)
                    check(prompt)
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)
                .disabled(answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || feedback != nil)

                if let expected {
                    Text("Era: \(expected)")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
            } else {
                Text("Questa carta non ha segmenti sufficienti per completare la frase.")
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Fine") { answerFocused = false }
            }
        }
    }

    private func check(_ prompt: FillInPrompt) {
        guard feedback == nil else { return }
        answerFocused = false
        let correct = prompt.accepts(answer)
        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
            expected = "\(prompt.expectedRomaji) · \(prompt.expectedKana)"
        }
        onAnswer(correct)
    }
}

private struct ReviewFeedbackBanner: View {
    let feedback: ReviewFeedback
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            feedbackIcon
            Text(feedback == .correct ? "Corretto" : "Da rivedere")
                .font(.subheadline.weight(.semibold))
            Spacer()
        }
        .foregroundStyle(feedback == .correct ? KotobaTheme.correct : KotobaTheme.review)
        .padding(14)
        .background(
            (feedback == .correct ? KotobaTheme.correct : KotobaTheme.review).opacity(0.10),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }

    @ViewBuilder
    private var feedbackIcon: some View {
        if reduceMotion {
            Image(systemName: symbolName)
                .font(.title3)
        } else {
            Image(systemName: symbolName)
                .font(.title3)
                .symbolEffect(.bounce, value: feedback)
        }
    }

    private var symbolName: String {
        feedback == .correct ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill"
    }
}
