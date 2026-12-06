import SwiftUI

// Presentato da LaunchFlowView a ogni avvio, dopo l'intro.
// Usa il callback onDone; nessun dato di studio.
// Istruzione utente: tutorial a ogni avvio + vibrazione anche nel tutorial.
struct OnboardingView: View {
    let onDone: () -> Void
    @State private var page = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "leaf",
            title: "Kotoba",
            text: "Le frasi che senti, spiegate e allenate. Una cosa alla volta, senza fretta."
        ),
        OnboardingPage(
            icon: "mic",
            title: "Cattura",
            text: "Scrivi come l'hai sentita. Kotoba chiede conferma prima di salvare."
        ),
        OnboardingPage(
            icon: "arrow.triangle.2.circlepath",
            title: "Allenati",
            text: "Ripasso, quiz, Dillo, ordine e conversazione: scegli tu, o segui Un minuto."
        ),
        OnboardingPage(
            icon: "sun.max",
            title: "Oggi",
            text: "Una sola azione per volta. Se non sai cosa fare, guarda la tile in alto."
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Salta") {
                    KotobaHaptics.play(.light)
                    onDone()
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(KotobaTheme.secondaryText)
            }
            .padding(.horizontal, KotobaTheme.margin)
            .padding(.top, 12)

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                    VStack(spacing: 24) {
                        Image(systemName: item.icon)
                            .font(.system(size: 44, weight: .regular))
                            .foregroundStyle(KotobaTheme.action)
                        Text(item.title)
                            .font(.largeTitle.weight(.bold))
                            .foregroundStyle(KotobaTheme.primaryText)
                        Text(item.text)
                            .font(.body)
                            .foregroundStyle(KotobaTheme.secondaryText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 320)
                    }
                    .padding(KotobaTheme.margin)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: page) { _, _ in
                KotobaHaptics.play(.selection)
            }

            HStack(spacing: 8) {
                ForEach(pages.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? KotobaTheme.action : KotobaTheme.border.opacity(0.25))
                        .frame(width: index == page ? 22 : 6, height: 6)
                        .animation(KotobaGuide.gentle(reduceMotion: false), value: page)
                }
            }
            .padding(.bottom, 18)
            .accessibilityHidden(true)

            Button {
                if page < pages.count - 1 {
                    withAnimation(.easeInOut(duration: 0.3)) { page += 1 }
                } else {
                    KotobaHaptics.play(.medium)
                    onDone()
                }
            } label: {
                Text(page < pages.count - 1 ? "Avanti" : "Inizia")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
            .padding(.horizontal, KotobaTheme.margin)
            .padding(.bottom, 24)
        }
        .background(KotobaTheme.background.ignoresSafeArea())
    }
}

private struct OnboardingPage {
    let icon: String
    let title: String
    let text: String
}
