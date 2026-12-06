import SwiftUI

// Presentato da HelpButton (KotobaGuide.swift), ProfileView e toolbar.
// Legge @AppStorage("guide.onboardingSeen") per "Rivedi il tutorial"; non scrive dati di studio.
// Istruzione utente: "non esistono tutorial... non so sezioni o tasti" + piano approvato.
struct HelpView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("guide.onboardingSeen") private var onboardingSeen = false

    var body: some View {
        NavigationStack {
            List {
                Section("Come funziona") {
                    HelpLine(
                        icon: "sun.max",
                        title: "Oggi",
                        text: "Una cosa alla volta: la tile in alto dice cosa ha senso fare adesso."
                    )
                    HelpLine(
                        icon: "mic",
                        title: "Cattura",
                        text: "Scrivi la frase come l'hai sentita. Kotoba la spiega e ti chiede conferma."
                    )
                    HelpLine(
                        icon: "arrow.triangle.2.circlepath",
                        title: "Allenati",
                        text: "Ripasso, quiz, Dillo, ordine e conversazione. Scegli tu o segui Un minuto."
                    )
                    HelpLine(
                        icon: "person.crop.circle",
                        title: "Profilo",
                        text: "Il livello, le frasi che tornano, i backup e le impostazioni."
                    )
                }

                Section("Le due domande") {
                    Text("La capisco: ti mostro la frase in giapponese e tu riconosci il significato.")
                    Text("La dico: ti mostro l'italiano e tu provi a dire la frase giapponese.")
                    Text("Non sono un voto. Servono a scegliere quando la rivedrai.")
                }

                Section("Glossario") {
                    GlossaryRow(term: "Carta", meaning: "Una frase che hai catturato e confermato.")
                    GlossaryRow(term: "Riconosco", meaning: "Capire una frase quando la vedi o la senti.")
                    GlossaryRow(term: "Produco", meaning: "Dire la frase giapponese partendo dall'italiano.")
                    GlossaryRow(term: "Scatola", meaning: "Quanto è lontana la prossima revisione: da 1 a 5.")
                    GlossaryRow(term: "L'ultimo vagone", meaning: "L'ordine delle idee: il verbo e il verdetto in fondo.")
                    GlossaryRow(term: "Momo", meaning: "Il personaggio con cui fai la conversazione guidata.")
                }

                Section {
                    Button {
                        onboardingSeen = false
                        dismiss()
                    } label: {
                        Label("Rivedi il tutorial", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .navigationTitle("Aiuto")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Chiudi") { dismiss() }
                }
            }
        }
    }
}

private struct HelpLine: View {
    let icon: String
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .frame(width: 24)
                .foregroundStyle(KotobaTheme.action)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.footnote).foregroundStyle(KotobaTheme.secondaryText)
            }
        }
    }
}

private struct GlossaryRow: View {
    let term: String
    let meaning: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(term).font(.subheadline.weight(.semibold))
            Text(meaning).font(.footnote).foregroundStyle(KotobaTheme.secondaryText)
        }
    }
}
