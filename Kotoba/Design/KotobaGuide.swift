import SwiftUI

// Chiamato da AllenatiView, ProfileView, RootTabView, TodayView, OnboardingView, HelpView.
// Nessun file esistente contiene motion/help/coach mark; nessun dato persistito.
// Istruzione utente: "risolvi e continua" + piano UX approvato (10 pattern motion, onboarding/help).
enum KotobaGuide {
    static func inkStamp(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.82)
    }

    static func cardFlip(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .asymmetric(
            insertion: .scale(scale: 0.96).combined(with: .opacity),
            removal: .opacity
        )
    }

    static func train(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .move(edge: .leading).combined(with: .opacity)
    }

    static func stagger(index: Int) -> Animation {
        .easeInOut(duration: 0.22).delay(Double(min(index, 6)) * 0.035)
    }

    static func progressRing(value: Double) -> some View {
        ZStack {
            Circle().stroke(KotobaTheme.border.opacity(0.15), lineWidth: 4)
            Circle()
                .trim(from: 0, to: max(0, min(value, 1)))
                .stroke(KotobaTheme.action, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 28, height: 28)
        .accessibilityHidden(true)
    }

    static func pageTurn(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        )
    }

    static func gentle(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.25)
    }
}

struct HelpButton: View {
    @State private var showingHelp = false

    var body: some View {
        Button {
            KotobaHaptics.play(.light)
            showingHelp = true
        } label: {
            Image(systemName: "questionmark.circle")
        }
        .accessibilityLabel("Aiuto")
        .sheet(isPresented: $showingHelp) {
            HelpView()
        }
    }
}

struct CoachMarkView: View {
    let onDone: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hand.tap")
                .font(.title3)
                .foregroundStyle(KotobaTheme.action)
            VStack(alignment: .leading, spacing: 6) {
                Text("Inizia da qui")
                    .font(.subheadline.weight(.semibold))
                Text("Cattura una frase, poi la trovi in Oggi. Il resto arriva da sé.")
                    .font(.footnote)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            Spacer(minLength: 8)
            Button("Ho capito") {
                KotobaHaptics.play(.light)
                onDone()
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.glass)
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, KotobaTheme.margin)
        .padding(.bottom, 12)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .accessibilityElement(children: .combine)
    }
}
