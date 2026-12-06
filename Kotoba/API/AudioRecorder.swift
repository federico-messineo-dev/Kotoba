import AVFoundation
import Foundation

@MainActor
final class AudioRecorder: ObservableObject {
    @Published private(set) var isRecording = false
    @Published var errorMessage: String?
    @Published private(set) var lastRecordingURL: URL?

    private var recorder: AVAudioRecorder?

    enum Permission {
        case granted
        case denied
        case undetermined
    }

    func permissionStatus() -> Permission {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: .granted
        case .denied: .denied
        case .undetermined: .undetermined
        @unknown default: .undetermined
        }
    }

    func requestPermission() async -> Bool {
        if permissionStatus() == .granted { return true }
        return await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func start() async {
        guard !isRecording else { return }
        guard await requestPermission() else {
            errorMessage = "Microfono non autorizzato. Attivalo in Impostazioni → Kotoba → Microfono."
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker])
            try session.setActive(true)

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("kotoba-review-\(UUID().uuidString).m4a")
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.prepareToRecord()
            guard recorder.record() else {
                errorMessage = "Non riesco a registrare. Riprova."
                return
            }
            self.recorder = recorder
            lastRecordingURL = url
            isRecording = true
            errorMessage = nil
        } catch {
            errorMessage = "Registrazione non disponibile (\(error.localizedDescription))."
        }
    }

    func stop() {
        recorder?.stop()
        recorder = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func cleanup() {
        if let lastRecordingURL {
            try? FileManager.default.removeItem(at: lastRecordingURL)
        }
        lastRecordingURL = nil
    }
}
