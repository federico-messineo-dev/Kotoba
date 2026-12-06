import SwiftData
import SwiftUI

// Le piccole cose che rendono viva una carta: immagine, indovina, aggancio, «ah!».
struct CardExtrasView: View {
    let card: Card
    @Query private var allCards: [Card]

    @State private var imageRevealed = false
    @State private var showingGuess = false
    @State private var showingHookEditor = false
    @State private var hookText = ""
    @State private var currentHook: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Button {
                    withAnimation(KotobaMotion.animation(reduceMotion: false)) {
                        imageRevealed.toggle()
                    }
                } label: {
                    Label(imageRevealed ? "Nascondi immagine" : "Guarda l'immagine", systemImage: "photo")
                }
                .buttonStyle(.glass)
                .tint(KotobaTheme.action)

                Button {
                    showingGuess = true
                } label: {
                    Label("Indovina", systemImage: "questionmark.circle")
                }
                .buttonStyle(.glass)
                .tint(KotobaTheme.action)
            }

            if imageRevealed {
                HStack(spacing: 12) {
                    Text(WordImage.emoji(romaji: card.romaji, translation: card.translationIT) ?? "🌱")
                        .font(.system(size: 54))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(card.romaji)
                            .font(.headline)
                            .foregroundStyle(KotobaTheme.primaryText)
                        Text("Un'immagine al posto della traduzione.")
                            .font(.caption)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .transition(KotobaMotion.transition(reduceMotion: false))
            }

            if let currentHook, !currentHook.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "face.smiling")
                        .foregroundStyle(KotobaTheme.action)
                    Text(currentHook)
                        .font(.subheadline)
                        .foregroundStyle(KotobaTheme.secondaryText)
                    Spacer(minLength: 0)
                    Button("Cambia") {
                        hookText = currentHook
                        showingHookEditor = true
                    }
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.action)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                Button("Aggiungi un aggancio buffo") {
                    hookText = ""
                    showingHookEditor = true
                }
                .buttonStyle(.glass)
                .tint(KotobaTheme.action)
            }

            if let insight = AhaFinder.insight(for: card, in: allCards) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(KotobaTheme.action)
                    Text(insight)
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .onAppear {
            currentHook = HookStore.hook(for: card.romaji)
        }
        .sheet(isPresented: $showingGuess) {
            NavigationStack {
                GuessView(card: card)
            }
            .presentationDetents([.medium, .large])
        }
        .alert("Aggancio", isPresented: $showingHookEditor) {
            TextField("es. kowai ≈ «cavoli!»", text: $hookText, axis: .vertical)
                .lineLimit(1...3)
            Button("Salva") {
                HookStore.set(hookText, for: card.romaji)
                currentHook = HookStore.hook(for: card.romaji)
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Una frase italiana che ti fa ricordare il suono. Anche stupida.")
        }
    }
}
