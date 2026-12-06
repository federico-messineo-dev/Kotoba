import SwiftUI

/// Un’unica porta d’ingresso all’avvio: intro breve, poi il tutorial completo.
/// Non decide se mostrarsi: lo fa sempre il chiamante, a ogni avvio.
struct LaunchFlowView: View {
    let onFinish: () -> Void

    @State private var stage: Stage = .intro

    var body: some View {
        ZStack {
            KotobaTheme.background.ignoresSafeArea()

            switch stage {
            case .intro:
                LaunchIntroView {
                    withAnimation(KotobaMotion.standard) {
                        stage = .tutorial
                    }
                }
                .transition(.opacity)
            case .tutorial:
                OnboardingView {
                    onFinish()
                }
                .transition(.opacity)
            }
        }
        .animation(KotobaMotion.standard, value: stage)
        .interactiveDismissDisabled()
        .onAppear {
            KotobaHaptics.prepare()
        }
    }

    private enum Stage: Hashable {
        case intro
        case tutorial
    }
}

/// Intro di 1,8 secondi: timbro, nome, promessa. Nessun testo da leggere in fretta.
struct LaunchIntroView: View {
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showSeal = false
    @State private var showTitle = false
    @State private var showPromise = false

    var body: some View {
        ZStack {
            KotobaTheme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                KotobaSeal(size: 72)
                    .scaleEffect(showSeal ? 1 : 0.72)
                    .opacity(showSeal ? 1 : 0)

                Text("Kotoba")
                    .font(KotobaTheme.sans(42, relativeTo: .largeTitle).weight(.bold))
                    .foregroundStyle(KotobaTheme.primaryText)
                    .opacity(showTitle ? 1 : 0)
                    .offset(y: showTitle ? 0 : 6)

                Text("Ascolta. Capisci. Parla.")
                    .font(KotobaTheme.sans(16, relativeTo: .body))
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .opacity(showPromise ? 1 : 0)
                    .offset(y: showPromise ? 0 : 4)
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
        }
        .task {
            await run()
        }
    }

    private func run() async {
        if reduceMotion {
            showSeal = true
            showTitle = true
            showPromise = true
            try? await Task.sleep(for: .milliseconds(700))
            onFinish()
            return
        }

        KotobaHaptics.play(.rigid)
        withAnimation(.easeOut(duration: 0.35)) {
            showSeal = true
        }

        try? await Task.sleep(for: .milliseconds(380))
        KotobaHaptics.play(.soft)
        withAnimation(.easeOut(duration: 0.30)) {
            showTitle = true
        }

        try? await Task.sleep(for: .milliseconds(320))
        withAnimation(.easeOut(duration: 0.30)) {
            showPromise = true
        }

        try? await Task.sleep(for: .milliseconds(1050))
        onFinish()
    }
}
