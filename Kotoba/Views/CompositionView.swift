import SwiftData
import SwiftUI

/// Mostra le frasi che l'utente può già dire con i segmenti che conosce,
/// quelle che si sbloccano con un pezzo nuovo e quelle a cui manca una parola.
///
/// Chiamata da `AllenatiView` (tile "Componi") e da `TodayView`
/// (`NextAction.sentence`). Scrive una Card solo quando l'utente aggiunge
/// una parola mancante, con backup prima.
struct CompositionView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.createdAt, order: .reverse) private var cards: [Card]
    @Query private var pieces: [Piece]
    @Query private var sentenceTries: [SentenceTry]

    @State private var selected: CompositionRecipe?
    @State private var errorMessage: String?
    @State private var addedWord: String?
    @State private var levelBefore = 1
    @State private var startedAt = Date.now
    @State private var summary: SessionSummary?
    @State private var completed: Set<String> = []
    @State private var correct = 0
    @State private var planLimit = 3

    private var all: [CompositionRecipe] {
        CompositionEngine.recipes(
            cards: cards,
            pieces: pieces,
            sentenceTries: sentenceTries,
            limit: 12
        )
    }
    private var visibleAll: [CompositionRecipe] { Array(all.prefix(planLimit)) }
    private var ready: [CompositionRecipe] { visibleAll.filter { $0.mode == .ready } }
    private var needsPiece: [CompositionRecipe] { visibleAll.filter { $0.mode == .needsPiece } }
    private var needsWord: [CompositionRecipe] { visibleAll.filter { $0.mode == .needsWord } }
    private var reactions: [Card] { CompositionEngine.reactions(cards: cards) }
    private var ingredients: [CompositionPart] { CompositionEngine.ingredients(cards: cards) }
    private var untypedCards: [Card] {
        let reactionIDs = Set(reactions.map(\.id))
        return cards.filter { card in
            guard card.isIntroduced, !card.isSuspended, !reactionIDs.contains(card.id) else { return false }
            if card.segments.isEmpty {
                return card.origine != CardOrigin.banco.rawValue
            }
            return card.segments.contains { $0.tipo == nil }
        }
    }

    var body: some View {
        ZStack {
            KotobaBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let summary {
                        SessionCompletionView(
                            summary: summary,
                            onRepeat: { resetSession() },
                            onNextLevel: { _ in resetSession() },
                            onClose: { resetSession() }
                        )
                    } else {
                    SectionBanner(
                        title: "Cosa puoi dire adesso",
                        subtitle: "Una frase alla volta. Se manca qualcosa, l'app te lo dice.",
                        systemImage: "puzzlepiece.extension",
                        tone: .lavender
                    )

                    if let addedWord {
                        Label("«\(addedWord)» aggiunta. La frase è più vicina.", systemImage: "checkmark.seal.fill")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(KotobaTheme.correct)
                    }

                    if ingredients.isEmpty {
                        compositionHint
                    }

                    if all.isEmpty && reactions.isEmpty && untypedCards.isEmpty {
                        emptyState
                    } else {
                        if !ready.isEmpty {
                            sectionTitle("Pronte")
                            ForEach(ready) { recipe in
                                recipeCard(recipe, tone: .lime)
                            }
                        }
                        if !needsPiece.isEmpty {
                            sectionTitle("Con un pezzo in più")
                            ForEach(needsPiece) { recipe in
                                recipeCard(recipe, tone: .lavender)
                            }
                        }
                        if !needsWord.isEmpty {
                            sectionTitle("Ti manca una parola")
                            ForEach(needsWord) { recipe in
                                recipeCard(recipe, tone: .pink)
                            }
                        }
                        if !ingredients.isEmpty {
                            sectionTitle("Le tue parole")
                            ingredientGrid
                        }
                        if !untypedCards.isEmpty {
                            sectionTitle("Da completare")
                            untypedList
                        }
                        if !reactions.isEmpty {
                            sectionTitle("Reazioni")
                            reactionList
                        }
                    }
                    }
                }
                .padding(.horizontal, KotobaTheme.margin)
                .padding(.vertical, 24)
                .padding(.bottom, 12)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Componi")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selected) { recipe in
            NavigationStack {
                SentenceView(composition: recipe) { id, understood in
                    complete(recipeID: id, understood: understood)
                }
            }
        }
        .alert("Errore", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .task {
            levelBefore = ProgressionRules.visibleLevel(profileLevel: AbilityEngine.shared.profile.level, highest: ProgressionStore.highestLevel())
            planLimit = ProgressionRules.plan(for: .composition, level: levelBefore, cardCount: max(1, all.count)).itemLimit
            startedAt = .now
            KotobaHaptics.play(.selection)
        }
    }

    private func complete(recipeID: String?, understood: Bool) {
        guard let recipeID, !completed.contains(recipeID) else { return }
        completed.insert(recipeID)
        if understood { correct += 1 }
        let target = max(1, min(planLimit, max(1, visibleAll.count)))
        if completed.count >= target {
            finish()
        }
    }

    private func finish() {
        summary = ProgressionRules.makeSummary(
            activity: .composition,
            levelBefore: levelBefore,
            correct: correct,
            total: max(1, completed.count),
            newItems: completed.count,
            duration: Date.now.timeIntervalSince(startedAt)
        )
    }

    private func resetSession() {
        summary = nil
        completed = []
        correct = 0
        startedAt = .now
        levelBefore = ProgressionRules.visibleLevel(profileLevel: AbilityEngine.shared.profile.level, highest: ProgressionStore.highestLevel())
        planLimit = ProgressionRules.plan(for: .composition, level: levelBefore, cardCount: max(1, all.count)).itemLimit
    }

    private var compositionHint: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Servono parole con un tipo", systemImage: "info.circle")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Le reazioni e le frasi intere non bastano per costruire: servono nomi, verbi o aggettivi. Aggiungi una parola nuova, oppure apri una carta e tocca Rigenera per farle classificare i pezzi.")
                .font(.caption)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            NavigationLink { DiscoveryView() } label: {
                Label("Aggiungi una parola nuova", systemImage: "sparkles")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var untypedList: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(untypedCards.prefix(6)) { card in
                NavigationLink { CardDetailView(card: card) } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.romaji)
                                .font(.callout.weight(.semibold))
                                .foregroundStyle(KotobaTheme.primaryText)
                            Text(card.translationIT)
                                .font(.caption)
                                .foregroundStyle(KotobaTheme.secondaryText)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    .padding(12)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            Text("Apri la carta e tocca Rigenera: l'IA aggiunge nome, verbo o aggettivo ai pezzi.")
                .font(.caption)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "square.stack.3d.up")
                .font(.largeTitle)
                .foregroundStyle(KotobaTheme.action)
            Text("Ancora niente da comporre")
                .font(.title3.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Cattura una frase, introducila e ripassala almeno una volta. Poi torna qui: le prime combinazioni compaiono da sole.")
                .font(.callout)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(KotobaTheme.mono(11, relativeTo: .caption2).weight(.semibold))
            .tracking(1.4)
            .foregroundStyle(KotobaTheme.secondaryText)
            .padding(.top, 4)
    }

    private func recipeCard(_ recipe: CompositionRecipe, tone: PhraseCardTone) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(recipe.frame.titolo)
                    .font(.footnote.weight(.semibold))
                    .textCase(.uppercase)
                    .tracking(1.0)
                Spacer()
                if recipe.mode == .ready {
                    Label("Pronta", systemImage: "checkmark.circle")
                        .font(.caption2.weight(.semibold))
                } else if let newPiece = recipe.newPiece {
                    Label("+ \(newPiece.kana)", systemImage: "sparkles")
                        .font(.caption2.weight(.semibold))
                } else {
                    Label("+ parola", systemImage: "sparkles")
                        .font(.caption2.weight(.semibold))
                }
            }
            .foregroundStyle(tone.foreground.opacity(0.75))

            Text(recipe.mode == .needsWord ? recipe.frame.schema : recipe.romaji)
                .font(KotobaTheme.sans(30, relativeTo: .largeTitle).weight(.bold))
                .foregroundStyle(tone.foreground)
                .minimumScaleFactor(0.65)
                .lineLimit(2)

            if recipe.mode != .needsWord {
                Text(recipe.kana)
                    .font(KotobaTheme.japaneseSerif(18, relativeTo: .title3))
                    .foregroundStyle(tone.foreground.opacity(0.75))
            }

            Text(recipe.italian.isEmpty ? recipe.frame.italiano : recipe.italian)
                .font(.callout)
                .foregroundStyle(tone.foreground.opacity(0.82))

            if !recipe.parts.isEmpty {
                HStack(spacing: 6) {
                    ForEach(recipe.parts) { part in
                        Text(part.romaji)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(tone.foreground.opacity(0.12), in: Capsule())
                    }
                }
            }

            if let missing = recipe.missingTitle {
                Label(missing, systemImage: "sparkles")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(tone.foreground.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }

            action(for: recipe, tone: tone)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone.background, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
                .stroke(tone.hasBorder ? tone.foreground.opacity(0.25) : .clear, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func action(for recipe: CompositionRecipe, tone: PhraseCardTone) -> some View {
        switch recipe.mode {
        case .ready, .needsPiece:
            Button {
                KotobaHaptics.play(.medium)
                selected = recipe
            } label: {
                Label(recipe.ready ? "Componi" : "Insegna e componi", systemImage: "arrow.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(tone.foreground)
        case .needsWord:
            if let word = recipe.suggestedWord {
                Button {
                    add(word)
                } label: {
                    Label("Aggiungi «\(word.romaji)»", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
            }
        case .reactionOnly, .empty:
            EmptyView()
        }
    }

    private var ingredientGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(ingredients.prefix(18)) { part in
                VStack(alignment: .leading, spacing: 2) {
                    Text(part.romaji)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Text(part.significato)
                        .font(.caption2)
                        .foregroundStyle(KotobaTheme.secondaryText)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(KotobaTheme.border, lineWidth: 1)
                )
            }
        }
    }

    private var reactionList: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(reactions) { card in
                HStack(spacing: 10) {
                    Text(card.romaji)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Text(card.translationIT)
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                        .lineLimit(1)
                }
            }
            Text("Le interiezioni non sono mattoni da soli: sono il tono della frase. Per ora restano qui.")
                .font(.caption)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func add(_ word: SlotWord) {
        guard !cards.contains(where: { $0.kana == word.kana || $0.romaji == word.romaji }) else {
            addedWord = word.romaji
            return
        }
        let card = Card(
            originalInput: word.romaji,
            context: "Parola aggiunta da Componi",
            romaji: word.romaji,
            kana: word.kana,
            translationIT: word.significato,
            literalTranslation: word.significato,
            register: "neutro",
            confidence: "alta",
            notes: "Aggiunta perché mancava per una frase in Componi.",
            segments: [
                Segment(
                    romaji: word.romaji,
                    kana: word.kana,
                    baseKana: word.kana,
                    baseRomaji: word.romaji,
                    meaningIT: word.significato,
                    tipo: word.tipo
                )
            ],
            origine: CardOrigin.banco.rawValue
        )
        card.isIntroduced = true
        card.introducedAt = .now
        modelContext.insert(card)
        do {
            try modelContext.save()
            try? BackupService.backup(context: modelContext, reason: "prima di aggiungere una parola per comporre")
            KotobaHaptics.play(.success)
            addedWord = word.romaji
        } catch {
            errorMessage = "Non sono riuscito ad aggiungerla. Riprova."
        }
    }
}
