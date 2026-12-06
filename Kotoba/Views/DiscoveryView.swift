import SwiftData
import SwiftUI

/// Mostra una proposta del Banco non ancora in libreria. L'utente può ascoltarla,
/// aggiungerla come carta o rimandarla a domani.
///
/// Chiamata da `AllenatiView` (NavigationLink "Una parola nuova").
struct DiscoveryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var cards: [Card]
    @Query private var progress: [BancoProgress]

    @StateObject private var speech = SpeechService()
    @State private var proposal: BancoExpression?
    @State private var added = false
    @State private var errorMessage: String?

    private let tone: PhraseCardTone = .pink

    var body: some View {
        ZStack {
            KotobaBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let proposal {
                        if added {
                            addedState(proposal)
                        } else {
                            proposalCard(proposal)
                        }
                    } else {
                        ContentUnavailableView(
                            "Nessuna proposta",
                            systemImage: "sparkles",
                            description: Text("Hai già incontrato tutte le espressioni di questo livello. Torna domani.")
                        )
                        .padding(.top, 40)
                    }
                }
                .padding(KotobaTheme.margin)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Una parola nuova")
        .navigationBarTitleDisplayMode(.inline)
        .task { load() }
        .alert("Errore", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func proposalCard(_ expression: BancoExpression) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("PROPOSTA")
                    .font(KotobaTheme.mono(11, relativeTo: .caption2).weight(.semibold))
                    .tracking(1.6)
                Spacer()
                Text("Livello \(expression.livello)")
                    .font(KotobaTheme.mono(11, relativeTo: .caption2))
            }
            .foregroundStyle(tone.foreground.opacity(0.75))

            Text(expression.romaji)
                .font(KotobaTheme.sans(34, relativeTo: .largeTitle).weight(.bold))
                .minimumScaleFactor(0.6)
                .lineLimit(2)

            Text(expression.kana)
                .font(KotobaTheme.japaneseSerif(20, relativeTo: .title3))
                .opacity(0.85)

            Text(expression.significato)
                .font(.title3.weight(.medium))

            if let situation = expression.situazione,
               let label = BancoStore.situations[situation] {
                Label(label, systemImage: "quote.bubble")
                    .font(.footnote)
                    .opacity(0.8)
            }

            Text("Coerente col tuo livello \(AbilityEngine.shared.profile.level). Aggiungila alla libreria e la ritroverai nel ripasso.")
                .font(.footnote)
                .opacity(0.75)

            HStack(spacing: 10) {
                Button {
                    KotobaHaptics.play(.light)
                    speech.speak(kana: expression.kana)
                } label: {
                    Label("Ascolta", systemImage: "speaker.wave.2")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)

                Button {
                    add(expression)
                } label: {
                    Label("Aggiungi", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)
            }
            .padding(.top, 4)

            Button("Non ora") {
                KotobaHaptics.play(.light)
                DiscoveryEngine.dismiss(expression)
                dismiss()
            }
            .font(.footnote)
            .opacity(0.75)
            .frame(maxWidth: .infinity)
        }
        .padding(20)
        .foregroundStyle(tone.foreground)
        .background(tone.background, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
    }

    private func addedState(_ expression: BancoExpression) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle)
                .foregroundStyle(KotobaTheme.correct)
            Text("Aggiunta alla libreria")
                .font(.title2.weight(.semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("«\(expression.romaji)» — \(expression.significato). La trovi nel ripasso e nelle combinazioni.")
                .font(.body)
                .foregroundStyle(KotobaTheme.secondaryText)
            Button("Torna ad Allenati") {
                KotobaHaptics.play(.light)
                dismiss()
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
    }

    private func add(_ expression: BancoExpression) {
        guard !cards.contains(where: { $0.romaji == expression.romaji || $0.kana == expression.kana }) else {
            added = true
            return
        }

        // La parola deve nascere già come mattone: senza `tipo` la
        // composizione non può usarla nei suoi schemi.
        let tipo = FrameCatalog.vocabulary.first { $0.romaji == expression.romaji }?.tipo ?? "sostantivo"
        let card = Card(
            originalInput: expression.romaji,
            context: "Proposta da Kotoba",
            romaji: expression.romaji,
            kana: expression.kana,
            translationIT: expression.significato,
            literalTranslation: expression.significato,
            register: "neutro",
            confidence: "alta",
            notes: "Aggiunta da una proposta di Kotoba.",
            segments: [
                Segment(
                    romaji: expression.romaji,
                    kana: expression.kana,
                    baseKana: expression.kana,
                    baseRomaji: expression.romaji,
                    meaningIT: expression.significato,
                    tipo: tipo
                )
            ],
            origine: CardOrigin.banco.rawValue,
            situazione: expression.situazione
        )
        modelContext.insert(card)
        do {
            try modelContext.save()
            try? BackupService.backup(context: modelContext, reason: "prima di aggiungere una parola proposta")
            KotobaHaptics.play(.success)
            added = true
        } catch {
            errorMessage = "Non sono riuscito ad aggiungerla. Riprova."
        }
    }

    private func load() {
        guard proposal == nil, !added else { return }
        proposal = DiscoveryEngine.proposal(
            banco: BancoStore.all,
            cards: cards,
            progress: progress,
            level: AbilityEngine.shared.profile.level
        )
    }
}
