import SwiftData
import SwiftUI

// La carta completa: frase, audio, traduzioni, segmenti, esempi e due assi.
// La aprono TodayView (frase del giorno, Tappa 5) e PatternsView (link, Tappa 6).
// Legge i campi di Card e su "Rigenera" li riscrive dopo conferma; nessun file esistente copre la carta completa.
struct CardDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    @Bindable var card: Card
    var onAudioPlayed: (() -> Void)? = nil

    @AppStorage("showKana") private var showKana = true
    @AppStorage("showKanji") private var showKanji = false
    @StateObject private var speech = SpeechService()
    @State private var revealKanji = false
    @State private var isRegenerating = false
    @State private var regeneration: DeepSeekAnalysis?
    @State private var showingRegeneration = false
    @State private var showingOrder = false
    @State private var showingSentence = false
    @State private var showingEditor = false
    @State private var showSentenceHint = false
    @State private var regenerationError: String?
    @State private var deleteError: String?
    @State private var showDeleteError = false

    var body: some View {
        ZStack {
            KotobaBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    phraseSection
                    audioSection
                    Button {
                        showingOrder = true
                    } label: {
                        Label("Vedi l'ordine", systemImage: "train.side.front.car")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .tint(KotobaTheme.action)
                    Button {
                        guard card.isIntroduced, card.recognitionBox >= 2 else {
                            showSentenceHint = true
                            return
                        }
                        KotobaHaptics.play(.light)
                        showingSentence = true
                    } label: {
                        Label("Usa in una frase", systemImage: "text.bubble")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .tint(KotobaTheme.action)
                    .accessibilityHint("Apre una frase da costruire con questa parola")
                    translationSection
                    CardExtrasView(card: card)
                    indicatorsSection
                    segmentsSection
                    examplesSection
                    if !card.notes.isEmpty {
                        notesSection
                    }
                    if let regenerationError {
                        Label(regenerationError, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.review)
                    }
                }
                .padding(.horizontal, KotobaTheme.margin)
                .padding(.top, 8)
                .padding(.bottom, 120)
            }
        }
        .navigationTitle("Carta")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await regenerate() }
                } label: {
                    if isRegenerating {
                        ProgressView()
                    } else {
                        Label("Rigenera", systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .disabled(isRegenerating)
                .accessibilityLabel("Rigenera la carta")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showingEditor = true
                    } label: {
                        Label("Modifica carta", systemImage: "pencil")
                    }
                    Button {
                        toggleSuspension()
                    } label: {
                        Label(card.isSuspended ? "Riattiva" : "Sospendi", systemImage: card.isSuspended ? "play.circle" : "pause.circle")
                    }
                    Button(role: .destructive) {
                        deleteCard()
                    } label: {
                        Label("Elimina carta", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Altre azioni")
            }
        }
        .sheet(isPresented: $showingRegeneration) {
            if let regeneration {
                RegenerationSheet(analysis: regeneration) {
                    apply(regeneration)
                }
            }
        }
        .sheet(isPresented: $showingOrder) {
            NavigationStack {
                WordOrderView(card: card, showsCloseButton: true)
            }
        }
        .sheet(isPresented: $showingEditor) {
            CardEditorView(card: card)
        }
        .sheet(isPresented: $showingSentence) {
            NavigationStack {
                SentenceView(preferredCardIDs: [card.id])
            }
        }
        .alert("Impossibile eliminare la carta", isPresented: $showDeleteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "")
        }
        .alert("Prima allenala", isPresented: $showSentenceHint) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Introduci la carta e portala almeno alla scatola 2: poi puoi usarla in una frase.")
        }
    }

    private var phraseSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(card.romaji)
                .font(.system(.largeTitle, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            if showKana, !card.kana.isEmpty {
                Text(card.kana)
                    .font(.title3)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if showKanji || revealKanji {
                if card.kanji.isEmpty {
                    Text("Nessun kanji per questa frase.")
                        .font(.subheadline)
                        .foregroundStyle(KotobaTheme.secondaryText)
                } else {
                    Text(card.kanji)
                        .font(.title2)
                        .foregroundStyle(KotobaTheme.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                }
            } else {
                Button {
                    withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                        revealKanji = true
                    }
                } label: {
                    Label("Mostra kanji", systemImage: "character.book.closed")
                }
                .buttonStyle(.glass)
                .tint(KotobaTheme.action)
            }

            HStack(spacing: 8) {
                Label(card.register, systemImage: "person.2")
                Text("·")
                Text("Confidenza \(card.confidence)")
            }
            .font(.caption)
            .foregroundStyle(KotobaTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var audioSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button {
                    if speech.isSpeaking {
                        speech.pauseOrResume()
                    } else {
                        speech.speak(kana: card.kana)
                        onAudioPlayed?()
                    }
                } label: {
                    Label(
                        speech.isSpeaking
                            ? (speech.isPaused ? "Riprendi" : "Pausa")
                            : "Ascolta",
                        systemImage: speech.isSpeaking
                            ? (speech.isPaused ? "play.fill" : "pause.fill")
                            : "speaker.wave.2.fill"
                    )
                    .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)

                Button {
                    speech.speak(kana: card.kana)
                    onAudioPlayed?()
                } label: {
                    Label("Ripeti", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.glass)

                Button {
                    speech.stop()
                } label: {
                    Image(systemName: "stop.fill")
                }
                .buttonStyle(.glass)
                .disabled(!speech.isSpeaking)
                .accessibilityLabel("Ferma audio")
            }

            if speech.isSpeaking {
                HStack(spacing: 8) {
                    Image(systemName: "waveform")
                        .symbolEffect(.variableColor.iterative, isActive: true)
                    Text(speech.isPaused ? "In pausa" : "In ascolto")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(KotobaTheme.action)
                .transition(.opacity)
            }

            if !speech.hasJapaneseVoice {
                Text("Nessuna voce giapponese installata: vai in Impostazioni > Accessibilità > Contenuto letto > Voci > Giapponese.")
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.review)
            }
            if let error = speech.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.review)
            }
        }
    }

    private var translationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(card.translationIT)
                .font(.body)
                .foregroundStyle(KotobaTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            if !card.literalTranslation.isEmpty {
                Text(card.literalTranslation)
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
    }

    private var indicatorsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("I due assi")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KotobaTheme.secondaryText)

            AxisIndicator(
                title: "Riconosco",
                systemImage: "ear",
                box: card.recognitionBox,
                nextReview: card.recognitionNextReview
            )
            AxisIndicator(
                title: "Produco",
                systemImage: "mic",
                box: card.productionBox,
                nextReview: card.productionNextReview
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
    }

    private var segmentsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Parola per parola")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KotobaTheme.secondaryText)

            if card.segments.isEmpty {
                Text("Nessun segmento salvato.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
            } else {
                ForEach(card.segments) { segment in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(segment.romaji)
                                .font(.headline)
                                .foregroundStyle(KotobaTheme.primaryText)
                            if showKana, !segment.kana.isEmpty {
                                Text(segment.kana)
                                    .font(.subheadline)
                                    .foregroundStyle(KotobaTheme.secondaryText)
                            }
                        }
                        if !segment.baseRomaji.isEmpty, segment.baseRomaji != segment.romaji {
                            Text("base: \(segment.baseRomaji)")
                                .font(.caption)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                        if !segment.meaningIT.isEmpty {
                            Text(segment.meaningIT)
                                .font(.subheadline)
                                .foregroundStyle(KotobaTheme.primaryText)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    if segment.id != card.segments.last?.id {
                        Divider()
                    }
                }
            }
        }
        .padding(16)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
    }

    private var examplesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("In contesti diversi")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KotobaTheme.secondaryText)

            if card.examples.isEmpty {
                Text("Nessun esempio salvato.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
            } else {
                ForEach(card.examples) { example in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(example.romaji)
                            .font(.headline)
                            .foregroundStyle(KotobaTheme.primaryText)
                        if showKana, !example.kana.isEmpty {
                            Text(example.kana)
                                .font(.subheadline)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                        Text(example.italian)
                            .font(.subheadline)
                            .foregroundStyle(KotobaTheme.primaryText)
                        HStack(spacing: 8) {
                            Button {
                                speech.speak(kana: example.kana)
                            } label: {
                                Label("Ascolta", systemImage: "speaker.wave.2.fill")
                            }
                            .buttonStyle(.glass)
                            Text(example.situation)
                                .font(.caption)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    if example.id != card.examples.last?.id {
                        Divider()
                    }
                }
            }
        }
        .padding(16)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Note")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KotobaTheme.secondaryText)
            Text(card.notes)
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.primaryText)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
    }

    @MainActor
    private func regenerate() async {
        isRegenerating = true
        regenerationError = nil
        defer { isRegenerating = false }

        do {
            let result = try await DeepSeekClient.analyze(
                input: card.originalInput,
                context: card.context.isEmpty ? nil : card.context,
                confirmedChoice: nil
            )
            guard result.status == "ok" || result.status == "ambiguo" else {
                regenerationError = "DeepSeek non ha riconosciuto la frase. La carta non è stata modificata."
                return
            }
            if let validationError = result.validationError() {
                regenerationError = validationError
                return
            }
            regeneration = result
            showingRegeneration = true
        } catch {
            regenerationError = error.localizedDescription
        }
    }

    @MainActor
    private func apply(_ analysis: DeepSeekAnalysis) {
        card.romaji = analysis.phrase.romaji
        card.kana = analysis.phrase.kana
        card.kanji = analysis.phrase.kanji
        card.translationIT = analysis.translationIT
        card.literalTranslation = analysis.literalTranslation
        card.register = analysis.normalizedRegister
        card.confidence = analysis.confidence
        card.notes = analysis.notes
        card.segments = analysis.segments
        card.examples = analysis.examples
        card.alternatives = analysis.alternatives
        do {
            try modelContext.save()
            showingRegeneration = false
            regeneration = nil
        } catch {
            regenerationError = "Non sono riuscito a salvare la carta: \(error.localizedDescription)"
        }
    }

    private func toggleSuspension() {
        do {
            try BackupService.backup(context: modelContext, reason: "prima di sospendere o riattivare")
            card.isSuspended.toggle()
            try modelContext.save()
            KotobaHaptics.play(.success)
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
        }
    }

    private func deleteCard() {
        do {
            try BackupService.backup(context: modelContext, reason: "pre-eliminazione")
            try DeletedCardsStore.add(card, reason: "eliminata")
            modelContext.delete(card)
            try modelContext.save()
            dismiss()
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
        }
    }
}

private struct AxisIndicator: View {
    let title: String
    let systemImage: String
    let box: Int
    let nextReview: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Label(title, systemImage: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
                Spacer()
                Text("Scatola \(box) di 5")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }

            HStack(spacing: 10) {
                ProgressView(value: Double(box), total: 5)
                    .tint(KotobaTheme.action)
                    .progressViewStyle(.linear)
                Text(nextReviewLabel)
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .fixedSize()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), scatola \(box) di 5, \(nextReviewLabel)")
    }

    private var nextReviewLabel: String {
        guard let nextReview else { return "non pianificato" }
        return nextReview.formatted(date: .abbreviated, time: .omitted)
    }
}

private struct RegenerationSheet: View {
    let analysis: DeepSeekAnalysis
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var speech = SpeechService()
    @State private var didListen = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Nuova interpretazione")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)

                    PhraseCard(
                        romaji: analysis.phrase.romaji,
                        kana: analysis.phrase.kana,
                        translation: analysis.translationIT
                    )

                    Button {
                        didListen = true
                        speech.speak(kana: analysis.phrase.kana)
                    } label: {
                        Label("Ascolta", systemImage: "speaker.wave.2.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)

                    if !speech.hasJapaneseVoice {
                        Text("Nessuna voce giapponese installata. Puoi comunque sostituire i dati, ma l'audio non funzionerà.")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.review)
                    }
                    if let error = speech.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.review)
                    }

                    Button {
                        onConfirm()
                    } label: {
                        Label("Sostituisci i dati", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)
                    .disabled(!didListen)

                    if !didListen {
                        Label("Ascolta la nuova frase prima di sostituirla", systemImage: "ear")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }

                    if analysis.status == "ambiguo", !analysis.alternatives.isEmpty {
                        Text("Altre interpretazioni possibili")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(KotobaTheme.secondaryText)
                        ForEach(analysis.alternatives) { alternative in
                            Text("\(alternative.romaji) — \(alternative.shortTranslationIT)")
                                .font(.subheadline)
                                .foregroundStyle(KotobaTheme.primaryText)
                        }
                    }
                }
                .padding(24)
            }
            .navigationTitle("Rigenera")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}
