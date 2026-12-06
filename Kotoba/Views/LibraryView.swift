import SwiftData
import SwiftUI

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.createdAt, order: .reverse) private var cards: [Card]
    @StateObject private var speech = SpeechService()
    @State private var query = ""
    @State private var filter: LibraryFilter = .all
    @State private var sort: LibrarySort = .recent
    @State private var errorMessage: String?

    private var results: [Card] {
        CardSearch.filter(cards, query: query, filter: filter, sort: sort)
    }

    var body: some View {
        List {
            Section {
                Picker("Filtro", selection: $filter) {
                    ForEach(LibraryFilter.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.menu)
                .tint(KotobaTheme.action)

                Picker("Ordina", selection: $sort) {
                    ForEach(LibrarySort.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.menu)
                .tint(KotobaTheme.action)
            }

            if results.isEmpty {
                ContentUnavailableView(
                    "Nessuna carta",
                    systemImage: "books.vertical",
                    description: Text(query.isEmpty ? "Prova un altro filtro." : "Nessun risultato per «\(query)».")
                )
                .listRowBackground(Color.clear)
            } else {
                Section("\(results.count) carte") {
                    ForEach(results) { card in
                        row(card)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(KotobaTheme.background.ignoresSafeArea())
        .navigationTitle("Libreria")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Romaji, kana, italiano…")
        .alert("Errore", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func row(_ card: Card) -> some View {
        HStack(spacing: 12) {
            NavigationLink {
                CardDetailView(card: card)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(card.romaji)
                            .font(.headline)
                            .foregroundStyle(KotobaTheme.primaryText)
                        if !card.isIntroduced {
                            Text("NUOVA")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(KotobaTheme.action)
                        }
                        if card.isSuspended {
                            Image(systemName: "pause.circle.fill")
                                .foregroundStyle(KotobaTheme.review)
                        }
                    }
                    Text(card.translationIT)
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.secondaryText)
                        .lineLimit(1)
                    HStack(spacing: 8) {
                        Text(card.kana)
                            .font(.caption2)
                            .foregroundStyle(KotobaTheme.secondaryText)
                        if CardSearch.needsCompletion(card) {
                            Label("Da completare", systemImage: "exclamationmark.triangle.fill")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(KotobaTheme.review)
                        }
                    }
                }
            }
            .buttonStyle(.plain)

            Button {
                speech.speak(kana: card.kana)
            } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .foregroundStyle(KotobaTheme.action)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ascolta \(card.romaji)")
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                delete(card)
            } label: {
                Label("Elimina", systemImage: "trash")
            }
        }
    }

    private func delete(_ card: Card) {
        do {
            try BackupService.backup(context: modelContext, reason: "pre-eliminazione")
            try DeletedCardsStore.add(card, reason: "eliminata dalla libreria")
            modelContext.delete(card)
            try modelContext.save()
            KotobaHaptics.play(.success)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
