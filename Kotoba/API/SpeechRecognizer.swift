import AVFoundation
import Foundation
import Speech

// I callback del tap audio e del riconoscimento arrivano su code di sistema.
// Questi box sono Sendable e permettono di attraversarle senza isolamento MainActor.
private final class RecognitionBufferBox: @unchecked Sendable {
    let request: SFSpeechAudioBufferRecognitionRequest
    init(_ request: SFSpeechAudioBufferRecognitionRequest) { self.request = request }
}

private final class RecognizerWeakBox: @unchecked Sendable {
    weak var recognizer: SpeechRecognizer?
    init(_ recognizer: SpeechRecognizer) { self.recognizer = recognizer }
}

// Ascolta un suono giapponese e lo trascrive. Usa il riconoscimento di iOS;
// se non è disponibile, VoiceInputButton lascia il campo di testo e avvisa.
@MainActor
final class SpeechRecognizer: ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var transcript = ""
    @Published var errorMessage: String?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP"))
    private var audioEngine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var timeoutTask: Task<Void, Never>?

    func start() async {
        guard !isRecording else { return }
        transcript = ""
        errorMessage = nil

        guard let recognizer, recognizer.isAvailable else {
            errorMessage = "Il riconoscimento vocale non è disponibile ora. Puoi scrivere la frase."
            return
        }

        guard await Self.requestPermissions() else {
            errorMessage = "Per ascoltarti servono microfono e riconoscimento vocale. Puoi attivarli in Impostazioni → Kotoba."
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let engine = AVAudioEngine()
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            // Riconoscimento sul server: l'on-device giapponese non è sempre
            // scaricato e su alcuni iPhone faceva terminare l'app all'avvio.
            request.requiresOnDeviceRecognition = false

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                errorMessage = "Il microfono non è pronto. Riprova tra un istante o scrivi la frase."
                stop()
                return
            }
            let requestBox = RecognitionBufferBox(request)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { @Sendable buffer, _ in
                // Il box è Sendable; il tap gira sulla coda audio, non sul main.
                requestBox.request.append(buffer)
            }

            engine.prepare()
            try engine.start()

            self.audioEngine = engine
            self.request = request
            isRecording = true

            let weakBox = RecognizerWeakBox(self)
            task = recognizer.recognitionTask(with: request) { @Sendable result, error in
                let text = result?.bestTranscription.formattedString
                let failed = error != nil
                Task { @MainActor in
                    guard let recognizer = weakBox.recognizer else { return }
                    if let text {
                        recognizer.transcript = text
                    }
                    if failed, recognizer.isRecording {
                        recognizer.stop()
                        if recognizer.transcript.isEmpty {
                            recognizer.errorMessage = "Non ho capito bene. Riprova o scrivi la frase."
                        }
                    }
                }
            }

            // Un suono, non una conversazione: si ferma da solo.
            timeoutTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(6))
                guard !Task.isCancelled else { return }
                await MainActor.run { self?.stop() }
            }
        } catch {
            errorMessage = "Non riesco ad ascoltare (\(error.localizedDescription)). Puoi scrivere la frase."
            stop()
        }
    }

    func stop() {
        timeoutTask?.cancel()
        timeoutTask = nil
        audioEngine?.stop()
        if let input = audioEngine?.inputNode {
            input.removeTap(onBus: 0)
        }
        request?.endAudio()
        task?.cancel()
        audioEngine = nil
        request = nil
        task = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // I callback di Speech/AVAudioApplication arrivano su code di sistema:
    // questa funzione deve essere nonisolated, altrimenti Swift 6 trappa
    // "dispatch_assert_queue" appena l'utente concede il permesso.
    nonisolated private static func requestPermissions() async -> Bool {
        let speechAuthorized: Bool = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        guard speechAuthorized else { return false }
        return await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }
}
