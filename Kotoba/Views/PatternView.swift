import SwiftUI

// La frase madre: dieci pezzi che ricorrono. Non è un libro di grammatica;
// è la raccolta che rende riconoscibili le frasi che senti.
struct PatternView: View {
    @StateObject private var speech = SpeechService()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SectionBanner(
                    title: "Frasi madri",
                    subtitle: "Le strutture che si ripetono, da ascoltare e riusare.",
                    systemImage: "text.book.closed",
                    tone: .lime
                )
                Text("I pezzi che tornano. Imparali ascoltandoli, non studiandoli.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(MotherPatterns.all) { pattern in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(pattern.titolo)
                                .font(.system(.headline, design: .default, weight: .semibold))
                                .foregroundStyle(KotobaTheme.primaryText)
                            Spacer()
                            Text(pattern.struttura)
                                .font(.caption.monospaced())
                                .foregroundStyle(KotobaTheme.action)
                        }
                        Text(pattern.romaji)
                            .font(.system(.title3, design: .default, weight: .medium))
                            .foregroundStyle(KotobaTheme.primaryText)
                        Text(pattern.kana)
                            .font(.system(.body, design: .default))
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Text(pattern.italiano)
                            .font(.subheadline)
                            .foregroundStyle(KotobaTheme.primaryText)
                        Text(pattern.nota)
                            .font(.caption)
                            .foregroundStyle(KotobaTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Button {
                                speech.speak(kana: pattern.kana)
                            } label: {
                                Label("Ascolta", systemImage: "speaker.wave.2.fill")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .buttonStyle(.glass)
                            .tint(KotobaTheme.action)
                            .accessibilityLabel("Ascolta \(pattern.romaji)")
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(KotobaTheme.border, lineWidth: 1))
                }
            }
            .padding(24)
        }
        .background(KotobaTheme.background.ignoresSafeArea())
        .navigationTitle("Frasi madri")
        .navigationBarTitleDisplayMode(.inline)
    }
}
