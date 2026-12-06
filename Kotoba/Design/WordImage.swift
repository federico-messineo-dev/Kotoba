import Foundation

// Parole come immagini: emoji e simboli, niente immagini generate né costi.
enum WordImage {
    private static let pairs: [(String, String)] = [
        ("mangiare", "🍚"), ("mangio", "🍚"), ("ramen", "🍜"), ("cibo", "🍙"),
        ("acqua", "💧"), ("bere", "💧"), ("casa", "🏠"), ("scuola", "🏫"),
        ("amico", "🫂"), ("amici", "🫂"), ("famiglia", "🏡"), ("gatto", "🐈"),
        ("cane", "🐕"), ("cuore", "🫶"), ("amore", "🫶"), ("paura", "😨"),
        ("spaventoso", "😨"), ("forte", "💪"), ("correre", "🏃"), ("andare", "🚶"),
        ("vedere", "👀"), ("guardare", "👀"), ("sentire", "👂"), ("ascoltare", "👂"),
        ("parlare", "💬"), ("dire", "💬"), ("bello", "✨"), ("carino", "🌸"),
        ("felice", "😊"), ("contento", "😊"), ("triste", "🌧️"), ("arrabbiato", "🌋"),
        ("sole", "☀️"), ("luna", "🌙"), ("notte", "🌙"), ("giorno", "🌤️"),
        ("mare", "🌊"), ("cielo", "🌌"), ("fuoco", "🔥"), ("neve", "❄️"),
        ("grazie", "🙏"), ("ciao", "👋"), ("scusa", "🙇"), ("sì", "✅"),
        ("no", "🙅"), ("grande", "🐘"), ("piccolo", "🐜"), ("veloce", "⚡"),
        ("lento", "🐢"), ("aspettare", "⌛"), ("capire", "💡"), ("sapere", "📖")
    ]

    static func emoji(romaji: String, translation: String) -> String? {
        let haystack = (romaji + " " + translation).lowercased()
        return pairs.first { haystack.contains($0.0) }?.1
    }
}
