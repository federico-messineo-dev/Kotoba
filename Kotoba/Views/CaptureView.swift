import SwiftData
import SwiftUI

struct CaptureView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Field: Hashable {
        case input, context
    }

    @State private var input = ""
    @State private var context = ""
    @State private var analysis: DeepSeekAnalysis?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var didListen = false
    @State private var showAlternatives = false
    @State private var showSaved = false
    @FocusState private var focusedField: Field?
    @StateObject private var speech = SpeechService()

    private var trimmedInput: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        TabScrollView(tabIndex: 2) {
            VStack(alignment: .leading, spacing: 24) {
                header
                SectionBanner(
                    title: "Da dove parte tutto",
                    subtitle: "Scrivi come l'hai sentita: pensa al suono, non alla grammatica.",
                    systemImage: "waveform",
                    tone: .blue
                )
                inputFields

                if isLoading {
                    loadingView
                        .transition(.opacity)
                } else if let analysis {
                    Group {
                        if analysis.status == "ambiguo" {
                            alternativesView(analysis)
                        } else {
                            previewView(analysis)
                        }
                    }
                    .transition(KotobaMotion.transition(reduceMotion: reduceMotion))
                    .id(analysis.phrase.romaji)
                }

                if let errorMessage {
                    errorView(errorMessage)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 40)
            .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: analysis?.phrase.romaji)
            .animation(KotobaMotion.animation(reduceMotion: reduceMotion), value: isLoading)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Cattura")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Abbassa tastiera") {
                    focusedField = nil
                }
                .font(.footnote.weight(.semibold))
            }
        }
        .alert("Carta salvata", isPresented: $showSaved) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("La carta è in Oggi: introducila con l'audio per ripassarla.")
        }
        .onChange(of: input) {
            if analysis != nil {
                analysis = nil
                didListen = false
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Come l'hai sentita?")
                .font(.title2.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Scrivi come ti suona, anche approssimativo. Pensiamo noi al resto.")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
    }

    private var inputFields: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("La frase")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                ZStack(alignment: .topLeading) {
                    if input.isEmpty {
                        Text("nanyattenno")
                            .font(.title3)
                            .foregroundStyle(KotobaTheme.secondaryText)
                            .padding(.top, 8)
                            .padding(.leading, 5)
                    }
                    TextEditor(text: $input)
                        .font(.title3)
                        .scrollContentBackground(.hidden)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .input)
                        .frame(minHeight: 72, maxHeight: 140)
                }
            }
            .padding(16)
            .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(KotobaTheme.border, lineWidth: 1)
            }

            HStack(spacing: 12) {
                VoiceInputButton(text: $input, compact: true)
                Text("Un suono, non per forza una frase perfetta.")
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Contesto (facoltativo)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                TextField("Anime, scena, situazione…", text: $context)
                    .font(.body)
                    .textInputAutocapitalization(.sentences)
                    .focused($focusedField, equals: .context)
                    .submitLabel(.done)
                    .onSubmit { focusedField = nil }
                    .foregroundStyle(KotobaTheme.primaryText)
            }
            .padding(16)
            .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(KotobaTheme.border, lineWidth: 1)
            }

            Button {
                Task { await request(confirmedChoice: nil) }
            } label: {
                Label("Spiega", systemImage: "sparkles")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .disabled(trimmedInput.isEmpty || isLoading)
        }
    }

    private var loadingView: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text("Sto ascoltando la frase…")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func alternativesView(_ analysis: DeepSeekAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Quale intendevi?")
                .font(.title3.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)

            hypothesisButton(
                romaji: analysis.phrase.romaji,
                kana: analysis.phrase.kana,
                translation: analysis.translationIT,
                confidence: analysis.confidence
            )

            ForEach(analysis.alternatives) { alternative in
                hypothesisButton(
                    romaji: alternative.romaji,
                    kana: alternative.kana,
                    translation: alternative.shortTranslationIT,
                    confidence: alternative.confidence
                )
            }
        }
    }

    private func hypothesisButton(
        romaji: String,
        kana: String,
        translation: String,
        confidence: String
    ) -> some View {
        Button {
            Task { await request(confirmedChoice: romaji) }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(romaji)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
                Text(kana)
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
                Text(translation)
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.primaryText)
                Text("Confidenza: \(confidence)")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(KotobaTheme.action.opacity(0.35), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }

    private func previewView(_ analysis: DeepSeekAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Anteprima")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KotobaTheme.secondaryText)

            PhraseCard(
                romaji: analysis.phrase.romaji,
                kana: analysis.phrase.kana,
                translation: analysis.translationIT
            )

            HStack(spacing: 12) {
                Button {
                    didListen = true
                    speech.speak(kana: analysis.phrase.kana)
                } label: {
                    Label(speech.isSpeaking ? "In ascolto…" : "Ascolta", systemImage: "speaker.wave.2.fill")
                }
                .buttonStyle(.glassProminent)
                .disabled(speech.isSpeaking)

                if speech.isSpeaking {
                    Image(systemName: "waveform")
                        .font(.title3)
                        .foregroundStyle(KotobaTheme.action)
                        .symbolEffect(.variableColor.iterative, isActive: true)
                        .transition(.opacity)
                }

                if !speech.hasJapaneseVoice {
                    Text("Voce giapponese non installata")
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.review)
                }
            }

            if let speechError = speech.errorMessage {
                Text(speechError)
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.review)
            }

            VStack(spacing: 12) {
                Button {
                    save(analysis)
                } label: {
                    Label("Salva", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .disabled(!didListen)

                Button("Non è questa") {
                    if analysis.alternatives.isEmpty {
                        self.analysis = nil
                    } else {
                        showAlternatives = true
                    }
                    didListen = false
                }
                .buttonStyle(.plain)
                .foregroundStyle(KotobaTheme.secondaryText)
            }

            if !didListen {
                Label("Ascolta la frase prima di salvarla", systemImage: "ear")
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
        }
        .sheet(isPresented: $showAlternatives) {
            alternativesSheet(analysis)
        }
    }

    private func alternativesSheet(_ analysis: DeepSeekAnalysis) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Altre interpretazioni")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    ForEach(analysis.alternatives) { alternative in
                        hypothesisButton(
                            romaji: alternative.romaji,
                            kana: alternative.kana,
                            translation: alternative.shortTranslationIT,
                            confidence: alternative.confidence
                        )
                    }
                }
                .padding(24)
            }
            .navigationTitle("Non è questa?")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") { showAlternatives = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func errorView(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Non ci sono riuscito", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(KotobaTheme.review)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
            Text("Il testo che hai scritto è ancora qui: correggilo e riprova.")
                .font(.caption)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(16)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @MainActor
    private func request(confirmedChoice: String?) async {
        isLoading = true
        errorMessage = nil
        didListen = false
        showAlternatives = false
        defer { isLoading = false }

        do {
            let result = try await DeepSeekClient.analyze(
                input: trimmedInput,
                context: context.isEmpty ? nil : context,
                confirmedChoice: confirmedChoice
            )
            if result.status == "non_riconosciuto" {
                self.analysis = nil
                errorMessage = "Non l'ho riconosciuta, prova a scriverla in un altro modo."
            } else {
                self.analysis = result
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save(_ analysis: DeepSeekAnalysis) {
        if let validationError = analysis.validationError() {
            errorMessage = validationError
            return
        }
        guard analysis.status == "ok" || analysis.status == "ambiguo" else { return }

        let card = Card(
            originalInput: trimmedInput,
            context: context,
            romaji: analysis.phrase.romaji,
            kana: analysis.phrase.kana,
            kanji: analysis.phrase.kanji,
            translationIT: analysis.translationIT,
            literalTranslation: analysis.literalTranslation,
            register: analysis.normalizedRegister,
            confidence: analysis.confidence,
            notes: analysis.notes,
            segments: analysis.segments,
            examples: analysis.examples,
            alternatives: analysis.alternatives
        )
        modelContext.insert(card)
        do {
            try modelContext.save()
            showSaved = true
            resetForm()
        } catch {
            errorMessage = "Non sono riuscito a salvare la carta: \(error.localizedDescription)"
        }
    }

    private func resetForm() {
        input = ""
        context = ""
        analysis = nil
        didListen = false
        showAlternatives = false
        errorMessage = nil
    }
}

#Preview {
    NavigationStack {
        CaptureView()
    }
    .modelContainer(for: Card.self, inMemory: true)
}
