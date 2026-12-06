import SwiftData
import SwiftUI

struct SentenceView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \Card.createdAt, order: .reverse) private var cards: [Card]
    @Query private var pieces: [Piece]
    @Query private var sentenceTries: [SentenceTry]

    @State private var recipe: SentenceRecipe?
    @State private var phrase = ""
    @State private var intent = ""
    @State private var feedback: SentenceFeedback?
    @State private var currentTry: SentenceTry?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var savedCardID: UUID?
    @State private var savedCard: Card?
    @FocusState private var focused: Bool

    /// Carte suggerite da Combinazioni; vuoto = scelta automatica.
    var preferredCardIDs: [UUID] = []
    /// Schema scelto in CompositionView; nil = vecchia modalità a due carte.
    var composition: CompositionRecipe? = nil
    /// Chiamata dopo il salvataggio, per il completamento della sessione Componi.
    var onCompleted: ((String?, Bool) -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if let recipe {
                    if let composition = recipe.composition {
                        compositionTarget(composition)
                    }
                    ingredients(recipe)
                    input
                    if isLoading {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Penso a come dirlo…")
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                    }
                    if let feedback {
                        feedbackView(feedback, recipe: recipe)
                    }
                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(KotobaTheme.review)
                            .font(.callout)
                    }
                } else {
                    ContentUnavailableView(
                        composition == nil ? "Ancora due parole" : "Frase non disponibile",
                        systemImage: "square.stack.3d.up",
                        description: Text(
                            composition == nil
                            ? "Servono almeno due carte introdotte con «riconosco» almeno 2. Introduci e ripassa qualche carta, poi torna."
                            : "Questo schema ha bisogno di una parola che non hai ancora. Torna a Componi e aggiungila."
                        )
                    )
                }
            }
            .padding(KotobaTheme.margin)
        }
        .background(KotobaBackground())
        .navigationTitle("Costruisci una frase")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Fine") { focused = false }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .task { reload() }
        .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: feedback)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Metti insieme le parole che conosci. Non dev'essere perfetta: il senso basta.")
                .font(.callout)
                .foregroundStyle(KotobaTheme.secondaryText)
            if let recipe {
                HStack(spacing: 8) {
                    Label("Stadio \(recipe.stage)", systemImage: "circle.dotted")
                    Text("·")
                    Text("\(recipe.ingredients.count) ingredienti")
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(KotobaTheme.action)
            }
        }
    }

    private func compositionTarget(_ composition: CompositionRecipe) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(composition.frame.titolo.uppercased())
                .font(KotobaTheme.mono(11, relativeTo: .caption2).weight(.semibold))
                .tracking(1.4)
                .foregroundStyle(KotobaTheme.action)
            Text(composition.romaji)
                .font(KotobaTheme.sans(30, relativeTo: .largeTitle).weight(.bold))
                .foregroundStyle(KotobaTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text(composition.kana)
                .font(KotobaTheme.japaneseSerif(18, relativeTo: .title3))
                .foregroundStyle(KotobaTheme.secondaryText)
            Text(composition.italian)
                .font(.callout)
                .foregroundStyle(KotobaTheme.secondaryText)
            HStack(spacing: 6) {
                ForEach(composition.parts) { part in
                    Text(part.romaji)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(KotobaTheme.surface, in: Capsule())
                        .overlay(Capsule().stroke(KotobaTheme.border))
                }
            }
            if let missingTitle = composition.missingTitle {
                Label(missingTitle, systemImage: "sparkles")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(KotobaTheme.action)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(KotobaTheme.border, lineWidth: 1)
        )
    }

    private func ingredients(_ recipe: SentenceRecipe) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Le tue parole")
                .font(.headline)
            HStack(spacing: 8) {
                ForEach(recipe.ingredients) { card in
                    Text(card.romaji)
                        .font(.callout.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(KotobaTheme.surface, in: Capsule())
                        .overlay(Capsule().stroke(KotobaTheme.border))
                }
            }
            if let newPiece = recipe.newPiece {
                Text("Puoi provare ad aggiungere: \(newPiece.kana) (\(newPiece.descrizione))")
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
        }
    }

    private var input: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("La tua frase")
                .font(.headline)
            TextEditor(text: $phrase)
                .focused($focused)
                .frame(minHeight: 90)
                .padding(12)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(KotobaTheme.border))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            TextField("Cosa volevi dire? (facoltativo)", text: $intent)
                .focused($focused)
                .padding(12)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(KotobaTheme.border))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            Button {
                Task { await submit() }
            } label: {
                Label("Fammi sentire", systemImage: "paperplane")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
            .disabled(phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
        }
    }

    private func feedbackView(_ feedback: SentenceFeedback, recipe: SentenceRecipe) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(esitoLabel(feedback.esito), systemImage: esitoIcon(feedback.esito))
                .font(.headline)
                .foregroundStyle(feedback.esito == "da_rivedere" ? KotobaTheme.review : KotobaTheme.correct)
                .accessibilityElement(children: .combine)

            if !feedback.capito.isEmpty {
                Text(feedback.capito)
                    .font(.body)
            }
            if feedback.esito != "non_capito" {
                VStack(alignment: .leading, spacing: 6) {
                    Text(feedback.versioneNaturale.romaji)
                        .font(.system(size: 28, weight: .semibold, design: .default))
                    Text(feedback.versioneNaturale.kana)
                        .font(.title3)
                        .foregroundStyle(KotobaTheme.secondaryText)
                    Text(feedback.versioneNaturale.traduzioneIT)
                        .font(.callout)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(KotobaTheme.border))

                if !feedback.pezzoNuovo.isNone {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Un pezzo nuovo: \(feedback.pezzoNuovo.kana)", systemImage: "sparkles")
                            .font(.headline)
                        Text(feedback.pezzoNuovo.spiegazioneIT)
                            .font(.callout)
                        Text("\(feedback.pezzoNuovo.esempio.romaji) — \(feedback.pezzoNuovo.esempio.italiano)")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KotobaTheme.action.opacity(0.10), in: RoundedRectangle(cornerRadius: 20))
                }
            }
            if !feedback.hoLasciatoStare.isEmpty {
                Text(feedback.hoLasciatoStare)
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            if !feedback.incoraggiamento.isEmpty {
                Text(feedback.incoraggiamento)
                    .font(.callout.weight(.medium))
            }

            if feedback.esito != "non_capito", feedback.esito != "da_rivedere" {
                HStack(spacing: 12) {
                    Button {
                        save(feedback, recipe: recipe)
                    } label: {
                        Label(savedCardID == nil ? "Salva la frase" : "Salvata", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)
                    .disabled(savedCardID != nil)

                    Button("Un'altra") {
                        reload()
                    }
                    .buttonStyle(.glass)
                }
            }

            if let savedCard {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Frase salvata", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(KotobaTheme.correct)
                    Text(savedCard.romaji)
                        .font(.system(.title3, design: .serif, weight: .semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Text(savedCard.translationIT)
                        .font(.callout)
                        .foregroundStyle(KotobaTheme.secondaryText)
                    NavigationLink("Apri la carta completa") {
                        CardDetailView(card: savedCard)
                    }
                    .buttonStyle(.glass)
                    .tint(KotobaTheme.action)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .padding(.top, 4)
    }

    private func esitoLabel(_ esito: String) -> String {
        switch esito {
        case "ok": "Si capisce"
        case "quasi": "Quasi: manca un dettaglio"
        case "da_rivedere": "Riproviamo insieme"
        default: "Non ho capito"
        }
    }

    private func esitoIcon(_ esito: String) -> String {
        esito == "ok" ? "checkmark.circle" : (esito == "non_capito" ? "questionmark.circle" : "circle.lefthalf.filled")
    }

    private func reload() {
        if let composition {
            recipe = SentenceEngine.makeCompositionRecipe(
                composition: composition,
                cards: cards,
                pieces: pieces
            )
        } else {
            recipe = SentenceEngine.makeRecipe(
                cards: cards,
                pieces: pieces,
                sentenceTries: sentenceTries,
                preferredCardIDs: preferredCardIDs
            )
        }
        phrase = ""
        intent = ""
        feedback = nil
        currentTry = nil
        savedCardID = nil
        savedCard = nil
        errorMessage = nil
    }

    private func submit() async {
        guard let recipe else { return }
        if let composition = recipe.composition {
            let problems = CompositionValidator.problems(phrase: phrase, recipe: composition)
            if !problems.isEmpty {
                errorMessage = problems.joined(separator: " ")
                return
            }
        }
        focused = false
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let prompt = SentenceEngine.userPrompt(recipe: recipe, phrase: phrase, intent: intent)
            let value = try await SentenceClient().analyze(
                prompt: prompt,
                allowedPieces: recipe.allowedPieces,
                knownPieces: recipe.knownPieces
            )
            feedback = value
            let attempt = SentenceTry(
                input: phrase,
                esito: value.esito,
                stadio: recipe.stage,
                ingredientiRaw: recipe.ingredients.map(\.romaji).joined(separator: ", "),
                fraseUtente: phrase,
                versioneNaturaleRaw: "\(value.versioneNaturale.romaji)|\(value.versioneNaturale.kana)|\(value.versioneNaturale.traduzioneIT)",
                pezzoNuovoID: value.pezzoNuovo.isNone ? nil : value.pezzoNuovo.id
            )
            modelContext.insert(attempt)
            try? modelContext.save()
            currentTry = attempt
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save(_ feedback: SentenceFeedback, recipe: SentenceRecipe) {
        guard savedCardID == nil, feedback.esito != "da_rivedere" else { return }
        let now = Date()
        let card = Card(
            originalInput: phrase,
            context: "Costruisci una frase",
            romaji: feedback.versioneNaturale.romaji,
            kana: feedback.versioneNaturale.kana,
            translationIT: feedback.versioneNaturale.traduzioneIT,
            origine: CardOrigin.mine.rawValue
        )
        card.isIntroduced = true
        card.introducedAt = now
        card.literalTranslation = feedback.capito
        var noteParts: [String] = []
        if !feedback.incoraggiamento.isEmpty { noteParts.append(feedback.incoraggiamento) }
        if !feedback.hoLasciatoStare.isEmpty { noteParts.append(feedback.hoLasciatoStare) }
        if !feedback.pezzoNuovo.isNone {
            noteParts.append("Pezzo nuovo: \(feedback.pezzoNuovo.romaji) — \(feedback.pezzoNuovo.spiegazioneIT)")
            let example = feedback.pezzoNuovo.esempio
            card.examples = [
                ExamplePhrase(
                    romaji: example.romaji,
                    kana: example.kana,
                    italian: example.italiano,
                    situation: "Esempio d'uso"
                )
            ]
        }
        card.notes = noteParts.joined(separator: "\n")
        let due = SRSEngine.nextReview(correct: true, currentBox: 1, from: now)
        card.recognitionBox = due.box
        card.productionBox = due.box
        card.recognitionNextReview = due.date
        card.productionNextReview = due.date
        modelContext.insert(card)

        if !feedback.pezzoNuovo.isNone {
            let existing = pieces.first { $0.id == feedback.pezzoNuovo.id }
            if existing == nil {
                modelContext.insert(Piece(id: feedback.pezzoNuovo.id))
            }
        }
        currentTry?.salvataCardID = card.id
        try? modelContext.save()
        let understood = !feedback.capito.isEmpty && feedback.capito.lowercased() != "no"
        AbilityEngine.shared.recordConversation(
            understood: understood ? 0.8 : 0.3,
            difficulty: 28,
            turns: 1,
            latency: 2.0,
            usedRepair: false,
            isCheck: false
        )
        AbilityEngine.shared.recordGrammar(stage: 1, score: understood ? 0.7 : 0.3)
        savedCardID = card.id
        savedCard = card
        phrase = ""
        intent = ""
        onCompleted?(composition?.id, understood)
    }
}
