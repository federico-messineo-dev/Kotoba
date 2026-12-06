import SwiftUI

// Preparati all'episodio: cinque espressioni tipiche di un genere,
// poi «L'ho sentita» per il conteggio della settimana. Nessuna IA.
struct EpisodePrepView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speech = SpeechService()

    private struct Genre: Identifiable {
        let id: String
        let name: String
        let situations: [Int]
    }

    private let genres = [
        Genre(id: "battle", name: "Scontro / battle", situations: [6, 4, 1]),
        Genre(id: "school", name: "Scuola", situations: [2, 7, 5]),
        Genre(id: "isekai", name: "Isekai / avventura", situations: [1, 6, 3]),
        Genre(id: "daily", name: "Quotidiano", situations: [3, 5, 2]),
        Genre(id: "sad", name: "Triste / rassegnato", situations: [8, 1]),
        Genre(id: "comedy", name: "Commedia", situations: [1, 3, 4])
    ]

    @State private var selected = "battle"
    @State private var heard: Set<String> = []
    @State private var weekCount = 0

    private var expressions: [BancoExpression] {
        let genre = genres.first { $0.id == selected } ?? genres[0]
        var result = BancoStore.all.filter { expression in
            guard let situation = expression.situazione else { return false }
            return genre.situations.contains(situation)
        }
        if result.count < 5 {
            let extras = BancoStore.all.filter { expression in
                !result.contains(where: { $0.romaji == expression.romaji }) && !expression.isSoundEffect
            }
            result.append(contentsOf: extras.prefix(5 - result.count))
        }
        return Array(result.prefix(5))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Prima di guardare, ascolta cinque espressioni che potresti sentire. Quando le riconosci davvero, segnale.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)

                Picker("Genere", selection: $selected) {
                    ForEach(genres) { genre in
                        Text(genre.name).tag(genre.id)
                    }
                }
                .pickerStyle(.menu)
                .tint(KotobaTheme.action)

                ForEach(expressions) { expression in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(expression.romaji)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(KotobaTheme.primaryText)
                        Text(expression.kana)
                            .font(.subheadline)
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Text(expression.significato)
                            .font(.subheadline)
                            .foregroundStyle(KotobaTheme.secondaryText)
                        HStack(spacing: 10) {
                            Button {
                                speech.speak(kana: expression.kana)
                            } label: {
                                Label("Ascolta", systemImage: "play.circle")
                            }
                            .buttonStyle(.glass)
                            .tint(KotobaTheme.action)

                            Button {
                                heard.insert(expression.romaji)
                                SightingStore.add(expression: expression.romaji, romaji: expression.romaji)
                                weekCount = SightingStore.weekCount()
                            } label: {
                                Label(heard.contains(expression.romaji) ? "Sentita" : "L'ho sentita", systemImage: "ear")
                            }
                            .buttonStyle(.glass)
                            .tint(heard.contains(expression.romaji) ? KotobaTheme.correct : KotobaTheme.secondaryText)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(KotobaTheme.border, lineWidth: 1)
                    }
                }

                Text("Questa settimana ne hai riconosciute \(weekCount).")
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            .padding(24)
        }
        .navigationTitle("Preparati")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Chiudi") { dismiss() }
            }
        }
        .onAppear { weekCount = SightingStore.weekCount() }
        .onChange(of: selected) {
            speech.stop()
            heard = []
        }
    }
}
