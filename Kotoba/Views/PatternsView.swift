import SwiftData
import SwiftUI

struct PatternsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.createdAt) private var cards: [Card]
    @State private var deleteError: String?
    @State private var showDeleteError = false

    private var patterns: [PatternOccurrence] {
        PatternEngine.patterns(from: cards)
    }

    var body: some View {
        ZStack {
            KotobaBackground()
            if patterns.isEmpty {
                ContentUnavailableView(
                    "Nessun pattern",
                    systemImage: "square.grid.2x2",
                    description: Text("I pezzi ricorrenti compaiono con almeno due carte.")
                )
            } else {
                List {
                    Section {
                        SectionBanner(
                            title: "Frasi che tornano",
                            subtitle: "I pezzi che compaiono in più carte, senza studiarli a memoria.",
                            systemImage: "square.grid.2x2",
                            tone: .pink
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                    ForEach(patterns) { pattern in
                        Section {
                            ForEach(pattern.cards) { card in
                                NavigationLink {
                                    CardDetailView(card: card)
                                } label: {
                                    HStack(spacing: 10) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(card.romaji)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(KotobaTheme.primaryText)
                                            Text(card.translationIT)
                                                .font(.caption)
                                                .lineLimit(1)
                                                .foregroundStyle(KotobaTheme.secondaryText)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(KotobaTheme.secondaryText)
                                    }
                                }
                                .listRowBackground(KotobaTheme.surface)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        delete(card)
                                    } label: {
                                        Label("Elimina", systemImage: "trash")
                                    }
                                }
                            }
                        } header: {
                            HStack(alignment: .firstTextBaseline) {
                                Text(pattern.romaji)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(KotobaTheme.primaryText)
                                Spacer()
                                Label("\(pattern.cardCount) carte", systemImage: "square.stack.3d.up")
                                    .font(.caption)
                                    .foregroundStyle(KotobaTheme.secondaryText)
                            }
                            .textCase(nil)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .contentMargins(.bottom, 100, for: .scrollContent)
            }
        }
        .navigationTitle("Pattern")
        .alert("Impossibile eliminare la carta", isPresented: $showDeleteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "")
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

#Preview {
    NavigationStack { PatternsView() }
        .modelContainer(for: Card.self, inMemory: true)
}
