import AVFoundation
import Combine
import Foundation

// TTS giapponese: riceve sempre il kana, mai il romaji.
// Con Fish Audio abilitato usa la voce realistica (con fallback al modello
// free); altrimenti usa AVSpeechSynthesizer.
@MainActor
final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private let fishClient = FishTTSClient()
    private var fishPlayer: AVAudioPlayer?

    @Published private(set) var isSpeaking = false
    @Published private(set) var isPaused = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var lastEngine = "iOS"

    var hasJapaneseVoice: Bool {
        preferredVoice != nil
    }

    var voiceName: String {
        preferredVoice?.name ?? "Nessuna voce giapponese"
    }

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func prepare() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: [])
        } catch {
            errorMessage = "Impossibile preparare l'audio: \(error.localizedDescription)"
        }
    }

    func speak(kana: String) {
        let text = kana.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            errorMessage = "Manca il kana da pronunciare."
            return
        }

        if FishConfig.enabled, let key = FishConfig.apiKey, !key.isEmpty {
            speakWithFish(text, key: key)
        } else {
            speakWithApple(text)
        }
    }

    private func speakWithApple(_ text: String) {
        guard let voice = preferredVoice else {
            errorMessage = "Nessuna voce giapponese installata. Vai in Impostazioni > Accessibilità > Contenuto letto > Voci > Giapponese."
            return
        }

        stop()
        prepare()
        errorMessage = nil
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = 0.42
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        isSpeaking = true
        isPaused = false
        lastEngine = "iOS"
        synthesizer.speak(utterance)
    }

    private func speakWithFish(_ text: String, key: String) {
        stop()
        prepare()
        errorMessage = nil

        let reference = FishConfig.referenceID
        let model = FishConfig.model
        let endpoint = FishConfig.endpoint
        let client = fishClient

        Task { @MainActor [weak self] in
            do {
                let synthesis = try await client.synthesize(
                    text: text,
                    key: key,
                    referenceID: reference,
                    model: model,
                    endpoint: endpoint
                )
                guard let self else { return }
                let player = try AVAudioPlayer(data: synthesis.audio)
                player.delegate = self
                player.prepareToPlay()
                player.play()
                self.fishPlayer = player
                self.isSpeaking = true
                self.isPaused = false
                self.lastEngine = synthesis.usedFreeModel ? "Fish free" : "Fish"
            } catch {
                guard let self else { return }
                self.errorMessage = (error as? LocalizedError)?.errorDescription
                    ?? "Fish Audio non disponibile: \(error.localizedDescription)"
                self.speakWithApple(text)
            }
        }
    }

    // Un solo bottone per play/pausa/riprendi.
    func pauseOrResume() {
        if let player = fishPlayer {
            if player.isPlaying {
                player.pause()
                isPaused = true
            } else {
                player.play()
                isPaused = false
            }
            return
        }

        guard synthesizer.isSpeaking else { return }
        if isPaused {
            synthesizer.continueSpeaking()
            isPaused = false
        } else {
            synthesizer.pauseSpeaking(at: .word)
            isPaused = true
        }
    }

    func stop() {
        fishPlayer?.stop()
        fishPlayer = nil
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
        isPaused = false
    }

    private var preferredVoice: AVSpeechSynthesisVoice? {
        let japanese = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("ja") }
            .sorted { qualityRank($0.quality) > qualityRank($1.quality) }
        // La voce di fallback deve essere femminile, come quella scelta in Fish.
        let female = japanese.filter { $0.gender == .female }
        let pool = female.isEmpty ? japanese : female
        return pool.first ?? AVSpeechSynthesisVoice(language: "ja-JP")
    }

    private func qualityRank(_ quality: AVSpeechSynthesisVoiceQuality) -> Int {
        switch quality {
        case .premium:
            return 3
        case .enhanced:
            return 2
        case .default:
            return 1
        @unknown default:
            return 0
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.isPaused = false
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.isPaused = false
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.fishPlayer = nil
            self.isSpeaking = false
            self.isPaused = false
        }
    }
}
