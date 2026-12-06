import SwiftUI

// Chiamato da RootTabView.swift (tab "Allenati", indice 1). Nessun file equivalente.
// Legge ReviewView/QuizView/DilloView/WordOrderView/GuidedConversationView; non scrive dati.
// Istruzione utente: "vai fai tutto..." + piano UX approvato (4 tab, Allenati).
struct AllenatiView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            KotobaBackground()
            TabScrollView(tabIndex: 1) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Allenati")
                                .font(.largeTitle.weight(.bold))
                                .foregroundStyle(KotobaTheme.primaryText)
                            Text("Scegli come vuoi far lavorare la memoria. Non devi fare tutto.")
                                .font(.subheadline)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                        Spacer()
                        HelpButton()
                    }
                    .padding(.horizontal, KotobaTheme.margin)

                    LevelBadge()
                        .padding(.horizontal, KotobaTheme.margin)

                    VStack(spacing: 12) {
                        NavigationLink { ReviewView() } label: {
                            PracticeTile(
                                title: "Ripasso",
                                subtitle: "Le carte che tornano oggi, due assi separati.",
                                systemImage: "arrow.triangle.2.circlepath",
                                tone: .blue
                            )
                        }
                        NavigationLink { QuizView() } label: {
                            PracticeTile(
                                title: "Quiz lampo",
                                subtitle: "Tre domande veloci, senza punteggi negativi.",
                                systemImage: "questionmark.bubble",
                                tone: .pink
                            )
                        }
                        NavigationLink { DiscoveryView() } label: {
                            PracticeTile(
                                title: "Una parola nuova",
                                subtitle: "Una proposta del Banco, coerente col tuo livello.",
                                systemImage: "sparkles",
                                tone: .blue
                            )
                        }
                        NavigationLink { LibraryView() } label: {
                            PracticeTile(
                                title: "Libreria",
                                subtitle: "Cerca, filtra e riascolta tutte le tue carte.",
                                systemImage: "books.vertical",
                                tone: .lavender
                            )
                        }
                        NavigationLink { CompositionView() } label: {
                            PracticeTile(
                                title: "Componi",
                                subtitle: "Una frase con le parole che conosci. Un pezzo alla volta.",
                                systemImage: "puzzlepiece.extension",
                                tone: .lavender
                            )
                        }
                        NavigationLink { ComboView() } label: {
                            PracticeTile(
                                title: "Combinazioni",
                                subtitle: "Due carte che possono stare nella stessa frase.",
                                systemImage: "rectangle.stack.badge.plus",
                                tone: .lavender
                            )
                        }
                        NavigationLink { DilloView() } label: {
                            PracticeTile(
                                title: "Dillo",
                                subtitle: "Italiano → giapponese, ad alta voce, poi confronta.",
                                systemImage: "mic",
                                tone: .lime
                            )
                        }
                        NavigationLink { WordOrderView() } label: {
                            PracticeTile(
                                title: "L'ultimo vagone",
                                subtitle: "L'ordine delle idee, dal verbo in fondo.",
                                systemImage: "train.side.front.car",
                                tone: .lavender
                            )
                        }
                        NavigationLink { GuidedConversationView() } label: {
                            PracticeTile(
                                title: "Conversazione guidata",
                                subtitle: "Una scena, cinque turni, Momo dall'altra parte.",
                                systemImage: "bubble.left.and.bubble.right",
                                tone: .paper
                            )
                        }
                    }
                    .buttonStyle(KotobaPressStyle())
                    .padding(.horizontal, KotobaTheme.margin)
                }
                .padding(.vertical, 24)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .animation(KotobaGuide.gentle(reduceMotion: reduceMotion), value: reduceMotion)
    }
}

private struct PracticeTile: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tone: PhraseCardTone

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.title2.weight(.medium))
                .foregroundStyle(tone.foreground)
                .frame(width: 52, height: 52)
                .background(tone.foreground.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(tone.foreground)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(tone.foreground.opacity(0.78))
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tone.foreground.opacity(0.65))
        }
        .padding(16)
        .background(tone.background, in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
                .stroke(tone.foreground.opacity(0.10), lineWidth: 1)
        )
    }
}
