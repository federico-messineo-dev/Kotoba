import SwiftUI

// Le modalità secondarie, in secondo piano rispetto a «Un minuto».
struct ExploreView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SectionBanner(
                        title: "Tutto il resto di Kotoba",
                        subtitle: "Funzioni facoltative, da aprire quando ti servono.",
                        systemImage: "square.grid.2x2",
                        tone: .lavender
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
                Section("Parlare") {
                    NavigationLink("Conversazione guidata") { GuidedConversationView() }
                    NavigationLink("Parla con Momo") { ChatView() }
                    NavigationLink("Dillo") { DilloView() }
                    NavigationLink("Ombreggiare") { ShadowingView() }
                }
                Section("L'ordine") {
                    NavigationLink("L'ultimo vagone") { WordOrderView() }
                    NavigationLink("Frasi da ricomporre") { RebuildView() }
                }
                Section("Prima di guardare") {
                    NavigationLink("Preparati all'episodio") { EpisodePrepView() }
                    NavigationLink("Prova iniziale") { PlacementTestView() }
                }
                Section("Conoscerti") {
                    NavigationLink("Il tuo livello") { AbilityProfileView() }
                    NavigationLink("Frasi madri") { PatternView() }
                    NavigationLink("Kit di sopravvivenza") { SurvivalKitView() }
                }
                Section("Leggere e ascoltare") {
                    NavigationLink("Storie") { StoryView() }
                    NavigationLink("Diario") { DiaryView() }
                    NavigationLink("Alfabeto") { AlphabetView() }
                    NavigationLink("Radio") { RadioView() }
                }
                Section {
                    Text("Tutto qui è facoltativo. La cosa importante è un minuto al giorno.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
            }
            .navigationTitle("Altro")
            .navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden)
            .background { KotobaBackground() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                }
            }
        }
    }
}
