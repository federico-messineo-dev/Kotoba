import SwiftUI

// Il kit di sopravvivenza: dodici frasi che salvano una giornata.
// Sta in Esplora; non aggiunge schede, non chiede dati, non è una lezione.
struct SurvivalLine: Identifiable, Hashable {
    let id: String
    let kana: String
    let romaji: String
    let italiano: String
}

enum SurvivalKit {
    static let lines: [SurvivalLine] = [
        SurvivalLine(id: "sumimasen", kana: "すみません", romaji: "sumimasen", italiano: "Scusi / Permesso"),
        SurvivalLine(id: "arigatou", kana: "ありがとうございます", romaji: "arigatou gozaimasu", italiano: "Grazie mille"),
        SurvivalLine(id: "kore", kana: "これをください", romaji: "kore o kudasai", italiano: "Questo, per favore"),
        SurvivalLine(id: "ikura", kana: "いくらですか", romaji: "ikura desu ka", italiano: "Quanto costa?"),
        SurvivalLine(id: "doko", kana: "トイレはどこですか", romaji: "toire wa doko desu ka", italiano: "Dov'è il bagno?"),
        SurvivalLine(id: "mizu", kana: "みずをください", romaji: "mizu o kudasai", italiano: "Acqua, per favore"),
        SurvivalLine(id: "daijoubu", kana: "だいじょうぶです", romaji: "daijoubu desu", italiano: "Va bene / Sto bene"),
        SurvivalLine(id: "mouichido", kana: "もういちどおねがいします", romaji: "mou ichido onegaishimasu", italiano: "Ancora una volta, per favore"),
        SurvivalLine(id: "yukkuri", kana: "ゆっくりおねがいします", romaji: "yukkuri onegaishimasu", italiano: "Piano, per favore"),
        SurvivalLine(id: "wakarimasen", kana: "わかりません", romaji: "wakarimasen", italiano: "Non capisco"),
        SurvivalLine(id: "tasuke", kana: "たすけてください", romaji: "tasukete kudasai", italiano: "Mi aiuti, per favore"),
        SurvivalLine(id: "okaikei", kana: "おかいけいおねがいします", romaji: "okaikei onegaishimasu", italiano: "Il conto, per favore")
    ]
}

struct SurvivalKitView: View {
    @StateObject private var speech = SpeechService()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Dodici frasi da portare con te. Non serve ricordarle tutte: scegline una e usala oggi.")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(SurvivalKit.lines) { line in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(line.romaji)
                                .font(.system(.headline, design: .default, weight: .semibold))
                                .foregroundStyle(KotobaTheme.primaryText)
                            Text(line.kana)
                                .font(.system(.subheadline, design: .default))
                                .foregroundStyle(KotobaTheme.secondaryText)
                            Text(line.italiano)
                                .font(.caption)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                        Spacer()
                        Button {
                            speech.speak(kana: line.kana)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.body)
                                .foregroundStyle(KotobaTheme.action)
                                .frame(width: 44, height: 44)
                                .background(KotobaTheme.action.opacity(0.08), in: Circle())
                        }
                        .buttonStyle(KotobaPressStyle())
                        .accessibilityLabel("Ascolta \(line.romaji)")
                    }
                    .padding(16)
                    .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(KotobaTheme.border, lineWidth: 1))
                }
            }
            .padding(24)
        }
        .background(KotobaTheme.background.ignoresSafeArea())
        .navigationTitle("Kit di sopravvivenza")
        .navigationBarTitleDisplayMode(.inline)
    }
}
