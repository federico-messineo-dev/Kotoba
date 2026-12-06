import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Card.createdAt) private var cards: [Card]
    @Query private var quizAnswers: [QuizAnswer]

    @AppStorage("showKana") private var showKana = true

    let onStartReview: () -> Void
    let onStartCapture: () -> Void

    @State private var showingSettings = false
    @State private var showingExplore = false
    @State private var introductionCard: Card?
    @State private var showingQuiz = false
    @State private var showingSentence = false
    @State private var showingOrder = false
    @State private var showingRebuild = false
    @State private var showDeleteError = false
    @State private var deleteError: String?

    init(onStartReview: @escaping () -> Void = {}, onStartCapture: @escaping () -> Void = {}) {
        self.onStartReview = onStartReview
        self.onStartCapture = onStartCapture
    }

    private var introducedCards: [Card] {
        cards.filter(\.isIntroduced)
    }

    private var introducedToday: [Card] {
        introducedCards
            .filter { card in
                guard let date = card.introducedAt else { return false }
                return Calendar.current.isDateInToday(date)
            }
            .sorted { ($0.introducedAt ?? .distantPast) < ($1.introducedAt ?? .distantPast) }
    }

    private var backlog: [Card] {
        cards.filter { !$0.isIntroduced }.sorted { $0.createdAt < $1.createdAt }
    }

    // La frase del giorno è già la prima carta nuova: qui restano le altre,
    // così ogni cattura salvata è visibile in Oggi.
    private var otherNewCards: [Card] {
        backlog.filter { $0.id != phraseOfTheDay?.id }
    }

    private var canIntroduce: Bool {
        !backlog.isEmpty
    }

    private var dueCards: [Card] {
        introducedCards.filter {
            SRSEngine.isDue($0.recognitionNextReview) || SRSEngine.isDue($0.productionNextReview)
        }
    }

    private var phraseOfTheDay: Card? {
        introducedToday.first
            ?? introducedCards.sorted { ($0.introducedAt ?? .distantPast) > ($1.introducedAt ?? .distantPast) }.first
            ?? backlog.first
    }

    private var hasQuizToday: Bool {
        quizAnswers.contains { Calendar.current.isDateInToday($0.data) }
    }

    private var nextAction: NextAction {
        NextActionPlanner.choose(cards: cards, hasQuizToday: hasQuizToday)
    }

    private func performNextAction() {
        switch nextAction {
        case .capture:
            onStartCapture()
        case .introduce:
            if let next = backlog.first { openIntroduction(for: next) }
        case .review:
            onStartReview()
        case .quiz:
            showingQuiz = true
        case .sentence:
            showingSentence = true
        case .order:
            showingOrder = true
        case .rest:
            showingExplore = true
        }
    }

    var body: some View {
        ZStack {
            KotobaBackground()
            TabScrollView(tabIndex: 0) {
                VStack(alignment: .leading, spacing: 24) {
                    HStack(spacing: 8) {
                        KotobaSeal(size: 26)
                        Text("Kotoba")
                            .font(.caption2.weight(.medium))
                            .tracking(2)
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Spacer()
                        HelpButton()
                    }

                    LevelBadge(compact: true)

                    PrimaryActionTile(action: nextAction, onTap: performNextAction)

                    if let phrase = phraseOfTheDay {
                        ZStack(alignment: .topTrailing) {
                            NavigationLink {
                                CardDetailView(card: phrase)
                            } label: {
                                PhraseCard(
                                    romaji: phrase.romaji,
                                    kana: showKana ? phrase.kana : nil,
                                    translation: phrase.translationIT,
                                    isPhraseOfTheDay: true,
                                    typewriter: true,
                                    tone: .blue
                                )
                            }
                            .buttonStyle(KotobaPressStyle(haptic: .soft))

                            Menu {
                                Button("Elimina carta", systemImage: "trash", role: .destructive) {
                                    KotobaHaptics.play(.warning)
                                    delete(phrase)
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.title3)
                                    .foregroundStyle(KotobaTheme.secondaryText)
                                    .padding(14)
                            }
                            .accessibilityLabel("Azioni per questa carta")
                        }
                        .transition(KotobaMotion.transition(reduceMotion: reduceMotion))
                        .id(phrase.id)

                        if !phrase.isIntroduced {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Carta nuova: introducila con l'audio prima di ripassarla.", systemImage: "sparkles")
                                    .font(.footnote)
                                    .foregroundStyle(KotobaTheme.secondaryText)

                                Button {
                                    KotobaHaptics.play(.medium)
                                    openIntroduction(for: phrase)
                                } label: {
                                    Label("Introduci la carta di oggi", systemImage: "tray.and.arrow.down")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.glassProminent)
                                .tint(KotobaTheme.action)
                            }
                        }
                    } else {
                        emptyState
                    }

                    if !otherNewCards.isEmpty {
                        otherNewCardsSection
                    }

                    if !introducedCards.isEmpty {
                        HStack(spacing: 16) {
                            Label("\(dueCards.count) carte dovute", systemImage: "clock.arrow.circlepath")
                            Spacer()
                            Label("\(introducedCards.count) introdotte", systemImage: "square.stack.3d.up")
                        }
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(KotobaTheme.secondaryText)
                    }

                    actionArea
                }
                .padding(.horizontal, KotobaTheme.margin)
                .padding(.vertical, 24)
                .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: phraseOfTheDay?.id)
                .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: backlog.count)
            }
            .contentMargins(.bottom, 120, for: .scrollContent)
        }
        .navigationTitle("Oggi")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    KotobaHaptics.play(.light)
                    showingExplore = true
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Altro")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    KotobaHaptics.play(.light)
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Impostazioni")
            }
        }
        .sheet(isPresented: $showingExplore) {
            ExploreView()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showingQuiz) {
            NavigationStack { QuizView() }
        }
        .sheet(isPresented: $showingSentence) {
            NavigationStack { SentenceView() }
        }
        .sheet(isPresented: $showingOrder) {
            NavigationStack { WordOrderView(showsCloseButton: true) }
        }
        .sheet(isPresented: $showingRebuild) {
            NavigationStack { RebuildView(showsCloseButton: true) }
        }
        .sheet(item: $introductionCard) { card in
            CardIntroductionView(card: card)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(KotobaTheme.background)
        }
        .alert("Impossibile eliminare la carta", isPresented: $showDeleteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "")
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "leaf")
                .font(.title)
                .foregroundStyle(KotobaTheme.action)
            Text("Tutto in ordine.")
                .font(.title3.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Cattura una frase o riposa. La frase del giorno arriva quando c'è una carta nuova.")
                .font(.body)
                .foregroundStyle(KotobaTheme.secondaryText)
            Button("Cattura una frase") {
                KotobaHaptics.play(.light)
                onStartCapture()
            }
            .buttonStyle(.glass)
            .tint(KotobaTheme.action)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(KotobaTheme.border, lineWidth: 1)
        }
    }

    private var otherNewCardsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label("Altre carte nuove", systemImage: "tray.full")
                Spacer()
                Text("\(otherNewCards.count)")
                    .monospacedDigit()
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(KotobaTheme.secondaryText)

            ForEach(Array(otherNewCards.enumerated()), id: \.element.id) { index, card in
                VStack(spacing: 10) {
                    PhraseCard(
                        romaji: card.romaji,
                        kana: showKana ? card.kana : nil,
                        translation: card.translationIT,
                        badge: "NUOVA",
                        tone: cardTone(for: index),
                        onTap: { openIntroduction(for: card) },
                        ctaTitle: "Introduci",
                        onCTA: { openIntroduction(for: card) }
                    )
                    .accessibilityHint("Introduci questa carta")

                    HStack {
                        Spacer()
                        Menu {
                            Button("Elimina carta", systemImage: "trash", role: .destructive) {
                                delete(card)
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.body)
                                .foregroundStyle(KotobaTheme.secondaryText)
                                .padding(8)
                        }
                        .accessibilityLabel("Azioni per \(card.romaji)")
                    }
                }
                .transition(.opacity)
            }
        }
        .transition(.opacity)
    }

    private func openIntroduction(for card: Card) {
        introductionCard = card
    }

    private func cardTone(for index: Int) -> PhraseCardTone {
        let tones: [PhraseCardTone] = [.pink, .lavender, .lime]
        return tones[index % tones.count]
    }

    @ViewBuilder
    private var actionArea: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                KotobaHaptics.play(.medium)
                startMinute()
            } label: {
                Label("Un minuto", systemImage: "timer")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
            .accessibilityHint("L'app sceglie un ripasso, un quiz o una carta nuova.")

            Text(MinutePlanner.hint(for: MinutePlanner.choose(cards: cards)))
                .font(.footnote)
                .foregroundStyle(KotobaTheme.secondaryText)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            Button {
                KotobaHaptics.play(.light)
                showingRebuild = true
            } label: {
                Label("Frasi da ricomporre", systemImage: "rectangle.3.group")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .tint(KotobaTheme.action)

            if !dueCards.isEmpty {
                Text("\(dueCards.count) carte da rivedere")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .frame(maxWidth: .infinity)
            } else if canIntroduce {
                Text("C'è una carta nuova da ascoltare.")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func startMinute() {
        switch MinutePlanner.choose(cards: cards) {
        case .review:
            onStartReview()
        case .quiz:
            showingQuiz = true
        case .introduce(let card):
            openIntroduction(for: card)
        case .sentence:
            showingSentence = true
        case .order:
            showingOrder = true
        case .capture:
            onStartCapture()
        }
    }

    private func delete(_ card: Card) {
        do {
            try BackupService.backup(context: modelContext, reason: "pre-eliminazione")
            try DeletedCardsStore.add(card, reason: "eliminata")
            modelContext.delete(card)
            try modelContext.save()
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
        }
    }
}

private struct CardIntroductionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let card: Card
    @State private var hasListened = false
    @State private var saveError: String?
    @State private var showSaveError = false

    var body: some View {
        NavigationStack {
            CardDetailView(
                card: card,
                onAudioPlayed: { hasListened = true }
            )
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") {
                        KotobaHaptics.play(.light)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .bottomBar) {
                    Button("Introduci") {
                        KotobaHaptics.play(.medium)
                        introduce()
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)
                    .disabled(!hasListened || card.isIntroduced)
                    .accessibilityHint(hasListened
                        ? "Introduci questa carta"
                        : "Ascolta prima la carta, poi introduci")
                }
            }
            .alert("Salvataggio non riuscito", isPresented: $showSaveError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(saveError ?? "Riprova.")
            }
        }
    }

    private func introduce() {
        // Una carta già introdotta non va riportata a scatola 1.
        guard !card.isIntroduced else {
            dismiss()
            return
        }

        let snapshot = (
            introducedAt: card.introducedAt,
            recognitionBox: card.recognitionBox,
            productionBox: card.productionBox,
            recognitionLastReview: card.recognitionLastReview,
            productionLastReview: card.productionLastReview,
            recognitionNextReview: card.recognitionNextReview,
            productionNextReview: card.productionNextReview
        )

        card.introduce()
        do {
            try modelContext.save()
            dismiss()
        } catch {
            card.isIntroduced = false
            card.introducedAt = snapshot.introducedAt
            card.recognitionBox = snapshot.recognitionBox
            card.productionBox = snapshot.productionBox
            card.recognitionLastReview = snapshot.recognitionLastReview
            card.productionLastReview = snapshot.productionLastReview
            card.recognitionNextReview = snapshot.recognitionNextReview
            card.productionNextReview = snapshot.productionNextReview
            saveError = "Non sono riuscito a salvare l'introduzione. Riprova."
            showSaveError = true
        }
    }
}

private struct PrimaryActionTile: View {
    let action: NextAction
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: action.systemImage)
                    .font(.title3.weight(.semibold))
                    .frame(width: 48, height: 48)
                    .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("COSA FACCIO ORA")
                        .font(KotobaTheme.mono(10))
                        .tracking(1.2)
                        .opacity(0.7)
                    Text(action.title)
                        .font(.headline)
                    Text(action.why)
                        .font(.footnote)
                        .opacity(0.8)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Image(systemName: "arrow.right")
                    .font(.headline)
            }
            .padding(18)
            .foregroundStyle(.white)
            .background(KotobaTheme.action, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(KotobaPressStyle(haptic: .medium))
    }
}

#Preview {
    NavigationStack { TodayView() }
}
