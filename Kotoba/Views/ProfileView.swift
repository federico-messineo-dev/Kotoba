import SwiftUI

// Chiamato da RootTabView.swift (tab "Profilo", indice 3). Nessun file equivalente.
// Apre AbilityProfileView, PatternsView, ExploreView, SettingsView, HelpView; non scrive dati.
// Istruzione utente: "vai fai tutto..." + piano UX approvato (Profilo con livello, Frasi che tornano, Aiuto).
struct ProfileView: View {
    @State private var showingExplore = false
    @State private var showingSettings = false
    @State private var showingHelp = false

    var body: some View {
        ZStack {
            KotobaBackground()
            TabScrollView(tabIndex: 3) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Profilo")
                                .font(.largeTitle.weight(.bold))
                                .foregroundStyle(KotobaTheme.primaryText)
                            Text("Il tuo livello, le frasi che tornano, i backup.")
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
                        NavigationLink { AbilityProfileView() } label: {
                            ProfileRow(
                                title: "Il tuo livello",
                                subtitle: "Dove sei, cosa stai allenando, cosa manca.",
                                systemImage: "chart.line.uptrend.xyaxis",
                                tone: .blue
                            )
                        }
                        NavigationLink { PatternsView() } label: {
                            ProfileRow(
                                title: "Frasi che tornano",
                                subtitle: "I pezzi e le strutture che riemergono.",
                                systemImage: "square.grid.2x2",
                                tone: .lavender
                            )
                        }
                        NavigationLink { LibraryView() } label: {
                            ProfileRow(
                                title: "Libreria",
                                subtitle: "Cerca e filtra tutte le carte, anche quelle nuove.",
                                systemImage: "books.vertical",
                                tone: .lavender
                            )
                        }
                        Button { showingExplore = true } label: {
                            ProfileRow(
                                title: "Esplora",
                                subtitle: "Storie, chat, alfabeto, radio, preparazione.",
                                systemImage: "safari",
                                tone: .pink
                            )
                        }
                        Button { showingSettings = true } label: {
                            ProfileRow(
                                title: "Impostazioni",
                                subtitle: "Chiavi, backup, notifiche, tema, dati.",
                                systemImage: "gearshape",
                                tone: .lime
                            )
                        }
                        Button { showingHelp = true } label: {
                            ProfileRow(
                                title: "Aiuto",
                                subtitle: "Come funziona Kotoba e cosa significano le parole.",
                                systemImage: "questionmark.circle",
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
        .sheet(isPresented: $showingExplore) { ExploreView() }
        .sheet(isPresented: $showingSettings) { SettingsView() }
        .sheet(isPresented: $showingHelp) { HelpView() }
    }
}

private struct ProfileRow: View {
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
