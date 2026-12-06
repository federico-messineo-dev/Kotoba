import SwiftUI

// Un solo bottone per dettare: lo usano Cattura e la Chiacchierata.
// Se iOS non capisce, il testo resta modificabile e l'errore è gentile.
struct VoiceInputButton: View {
    @Binding var text: String
    var compact = false
    /// Cambiando questo valore il bottone ferma l'ascolto e svuota il campo.
    /// Serve quando la schermata passa alla frase successiva.
    var resetToken = 0

    @StateObject private var recognizer = SpeechRecognizer()
    @State private var errorMessage: String?
    @State private var ignoreTranscript = false

    var body: some View {
        Button {
            if recognizer.isRecording {
                recognizer.stop()
                if !recognizer.transcript.isEmpty {
                    text = recognizer.transcript
                }
            } else {
                ignoreTranscript = false
                Task {
                    await recognizer.start()
                    if let message = recognizer.errorMessage {
                        errorMessage = message
                    }
                }
            }
        } label: {
            Label(
                recognizer.isRecording ? "Ti ascolto…" : "Parla",
                systemImage: recognizer.isRecording ? "waveform" : "mic"
            )
            .font(compact ? .subheadline.weight(.semibold) : .callout.weight(.semibold))
            .frame(maxWidth: compact ? nil : .infinity)
        }
        .buttonStyle(.glass)
        .tint(recognizer.isRecording ? KotobaTheme.review : KotobaTheme.action)
        .onChange(of: recognizer.transcript) { _, value in
            guard !ignoreTranscript, recognizer.isRecording, !value.isEmpty else { return }
            text = value
        }
        .onChange(of: recognizer.isRecording) { _, recording in
            if !recording, !ignoreTranscript, !recognizer.transcript.isEmpty {
                text = recognizer.transcript
            }
        }
        .onChange(of: resetToken) { _, _ in
            ignoreTranscript = true
            recognizer.stop()
            text = ""
            errorMessage = nil
        }
        .onDisappear { recognizer.stop() }
        .alert("Voce", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Va bene", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .accessibilityHint("Ascolta un suono giapponese e lo scrive nel campo; puoi correggerlo.")
    }
}
