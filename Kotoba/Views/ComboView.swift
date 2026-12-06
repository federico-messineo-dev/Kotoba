import SwiftData
import SwiftUI

/// Mostra le coppie di carte che condividono un pezzo e portano a
/// "Costruisci una frase" con quelle due carte già scelte.
struct ComboView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Card.createdAt, order: .reverse) private var cards: [Card]
    @Query private var sentenceTries: [SentenceTry]

    private var opportunities: [ComboOpportunity] {
        ComboEngine.opportunities(cards: cards, sentenceTries: sentenceTries, limit: 5)
    }

    var body: some View {
        ZStack {
            KotobaBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Due carte che si parlano. Scegline una e prova a costruire la frase.")
                        .font(.subheadline)
                        .foregroundStyle(KotobaTheme.secondaryText)

                    if opportunities.isEmpty {
                        emptyState
                    } else {
                        ForEach(opportunities) { opportunity in
                            row(opportunity)
                        }
                    }
                }
                .padding(.horizontal, KotobaTheme.margin)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .navigationTitle("Combinazioni")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Nessuna combinazione nuova", systemImage: "rectangle.stack.badge.plus")
                .font(.headline)
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Ti servono almeno due carte introdotte che condividono una parola, oppure hai già provato tutte le coppie possibili. Puoi sempre usarne due a mano in Costruisci una frase.")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
                .fill(KotobaTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
                        .stroke(KotobaTheme.border, lineWidth: 1)
                )
        )
    }

    private func row(_ opportunity: ComboOpportunity) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                ForEach(Array(opportunity.cards.enumerated()), id: \.element.id) { index, card in
                    if index > 0 {
                        Text("+")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    Text(card.romaji)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                }
            }

            Text(opportunity.explanation)
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)

            HStack(spacing: 6) {
                Text("In comune")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Text(opportunity.sharedPiece)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KotobaTheme.action)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(KotobaTheme.action.opacity(0.12), in: Capsule())
            }

            NavigationLink {
                SentenceView(preferredCardIDs: opportunity.cards.map(\.id))
            } label: {
                Text("Componi")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(KotobaTheme.action, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
                .fill(KotobaTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
                        .stroke(KotobaTheme.border, lineWidth: 1)
                )
        )
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: opportunities.count)
    }
}
