import SwiftUI

/// Intestazione colorata e riutilizzabile per le sezioni che non sono Oggi.
/// Tiene la stessa grammatica visiva delle tile: superficie piena, icona,
/// titolo e una riga di spiegazione.
struct SectionBanner: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tone: PhraseCardTone

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tone.foreground)
                .frame(width: 46, height: 46)
                .background(tone.foreground.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(tone.foreground)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(tone.foreground.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
                .fill(tone.background)
        )
        .accessibilityElement(children: .combine)
    }
}
