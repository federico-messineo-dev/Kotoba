import Foundation

// Aggancio buffo per ricordare una parola: un'immagine mentale in italiano.
// Lo usano CardExtrasView e V3FeatureTests; vive in UserDefaults, non in SwiftData.
enum HookStore {
    private static let key = "kotoba.hooks.v1"

    private static let defaults: [String: String] = [
        "kowai": "kowai ≈ «cavoli!»: qualcosa che spaventa",
        "sugoi": "sugoi ≈ «che figo!»",
        "maji": "maji ≈ «maddai!»",
        "yabai": "yabai ≈ «ci siamo giocati tutto»",
        "nani": "nani ≈ «niente?» detto con la faccia giusta",
        "baka": "baka ≈ «bacucco»",
        "arigatou": "arigatou ≈ «grazie, eh»",
        "gomen": "gomen ≈ «gomena»: mi sono impigliato",
        "itai": "itai ≈ «ahi!»",
        "oishii": "oishii ≈ «buonissimo»"
    ]

    static func hook(for romaji: String) -> String? {
        let clean = romaji.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        if let custom = stored()[clean], !custom.isEmpty { return custom }
        return defaults[clean]
    }

    static func set(_ hook: String, for romaji: String) {
        let clean = romaji.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        var all = stored()
        let trimmed = hook.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            all.removeValue(forKey: clean)
        } else {
            all[clean] = trimmed
        }
        if let data = try? JSONEncoder().encode(all) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private static func stored() -> [String: String] {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let hooks = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return hooks
    }
}
