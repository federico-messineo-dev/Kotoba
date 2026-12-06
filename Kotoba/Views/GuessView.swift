import SwiftUI

// Indovina prima: ascolta, prova a intuire, poi scopri. Lo apre CardExtrasView.
struct GuessView: View {
    let card: Card
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speech = SpeechService()
    @State private var revealed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Ascolta ancora una volta. Cosa vuol dire?")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)

                Text(card.romaji)
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
                Text(card.kana)
                    .font(.title3)
                    .foregroundStyle(KotobaTheme.secondaryText)

                Button {
                    speech.speak(kana: card.kana)
                } label: {
                    Label("Ascolta", systemImage: "play.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)

                if revealed {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(card.translationIT)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(KotobaTheme.primaryText)
                        if !card.literalTranslation.isEmpty {
                            Text(card.literalTranslation)
                                .font(.subheadline)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                } else {
                    Button("Scopri il significato") {
                        withAnimation(KotobaMotion.animation(reduceMotion: false)) {
                            revealed = true
                        }
                    }
                    .buttonStyle(.glass)
                    .tint(KotobaTheme.action)
                }

                Button("Chiudi") { dismiss() }
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .frame(maxWidth: .infinity)
            }
            .padding(24)
        }
        .navigationTitle("Indovina")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { speech.speak(kana: card.kana) }
    }
}
