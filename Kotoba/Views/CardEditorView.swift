import SwiftData
import SwiftUI

// Correzione manuale di una carta: campi principali e tipo dei segmenti.
// Salva solo dopo una validazione minima e un backup.
struct CardEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let card: Card

    @State private var originalInput: String
    @State private var romaji: String
    @State private var kana: String
    @State private var kanji: String
    @State private var translationIT: String
    @State private var literalTranslation: String
    @State private var register: String
    @State private var notes: String
    @State private var segments: [Segment]
    @State private var errorMessage: String?

    private let registers = ["confidenziale", "neutro", "educato", "formale", "volgare"]
    private let tipi = ["sostantivo", "verbo", "aggettivo", "avverbio", "interiezione", "particella", "espressione"]

    init(card: Card) {
        self.card = card
        _originalInput = State(initialValue: card.originalInput)
        _romaji = State(initialValue: card.romaji)
        _kana = State(initialValue: card.kana)
        _kanji = State(initialValue: card.kanji)
        _translationIT = State(initialValue: card.translationIT)
        _literalTranslation = State(initialValue: card.literalTranslation)
        _register = State(initialValue: card.register)
        _notes = State(initialValue: card.notes)
        _segments = State(initialValue: card.segments)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    field("Come l'hai sentita", text: $originalInput)
                    field("Romaji", text: $romaji)
                    field("Kana", text: $kana)
                    field("Kanji (opzionale)", text: $kanji)
                    field("Traduzione italiana", text: $translationIT)
                    field("Traduzione letterale", text: $literalTranslation)
                    field("Note", text: $notes, axis: .vertical)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Registro")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Picker("Registro", selection: $register) {
                            ForEach(registers, id: \.self) { item in
                                Text(item.capitalized).tag(item)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(KotobaTheme.action)
                    }

                    Divider().overlay(KotobaTheme.border)

                    HStack {
                        Text("Pezzi")
                            .font(.headline)
                            .foregroundStyle(KotobaTheme.primaryText)
                        Spacer()
                        Button {
                            segments.append(Segment(romaji: "", kana: "", baseKana: "", baseRomaji: "", meaningIT: ""))
                        } label: {
                            Label("Aggiungi", systemImage: "plus")
                        }
                        .buttonStyle(.glass)
                        .tint(KotobaTheme.action)
                    }

                    ForEach($segments) { $segment in
                        segmentEditor($segment)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.callout)
                            .foregroundStyle(KotobaTheme.review)
                    }
                }
                .padding(20)
            }
            .background(KotobaTheme.background.ignoresSafeArea())
            .navigationTitle("Modifica carta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salva") { save() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func field(_ title: String, text: Binding<String>, axis: Axis = .horizontal) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(KotobaTheme.secondaryText)
            TextField(title, text: text, axis: axis)
                .lineLimit(axis == .vertical ? 3...6 : 1...1)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(12)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(KotobaTheme.border, lineWidth: 1))
        }
    }

    private func segmentEditor(_ segment: Binding<Segment>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Romaji", text: segment.romaji)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.callout.weight(.semibold))
                TextField("Kana", text: segment.kana)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.callout)
            }
            HStack {
                TextField("Base kana", text: segment.baseKana)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Base romaji", text: segment.baseRomaji)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            TextField("Significato", text: segment.meaningIT)
            Picker("Tipo", selection: Binding(
                get: { segment.wrappedValue.tipo ?? "" },
                set: { segment.wrappedValue.tipo = $0.isEmpty ? nil : $0 }
            )) {
                Text("Non classificato").tag("")
                ForEach(tipi, id: \.self) { tipo in
                    Text(tipo.capitalized).tag(tipo)
                }
            }
            .pickerStyle(.menu)
            .tint(KotobaTheme.action)
        }
        .padding(12)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(KotobaTheme.border, lineWidth: 1))
    }

    private func save() {
        let cleanRomaji = romaji.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanKana = kana.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTranslation = translationIT.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanRomaji.isEmpty, !cleanKana.isEmpty, !cleanTranslation.isEmpty else {
            errorMessage = "Romaji, kana e traduzione italiana sono obbligatori."
            return
        }

        do {
            try BackupService.backup(context: modelContext, reason: "prima di modificare una carta")
            card.originalInput = originalInput
            card.romaji = cleanRomaji
            card.kana = cleanKana
            card.kanji = kanji
            card.translationIT = cleanTranslation
            card.literalTranslation = literalTranslation
            card.register = register
            card.notes = notes
            card.segments = segments.filter { !$0.romaji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            try modelContext.save()
            KotobaHaptics.play(.success)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
