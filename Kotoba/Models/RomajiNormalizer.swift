import Foundation

// Confronto tollerante del romaji: Hepburn e kunrei, diacritici, spazi e apostrofi.
// Chiamato da ReviewView/ProductionFillReviewView e da KotobaTests/RomajiNormalizerTests.
// Legge e restituisce solo String; nessun dato persistito.
enum RomajiNormalizer {
    static func normalize(_ input: String) -> String {
        var text = input
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()

        // Spazi, apostrofi, trattini e punteggiatura non contano.
        text = text.replacingOccurrences(of: "[\\s'’\\-]", with: "", options: .regularExpression)
        text = String(text.filter { $0.isASCII && $0.isLetter })

        // Kunrei-shiki e varianti italiane -> Hepburn.
        let replacements: [(String, String)] = [
            ("sya", "sha"), ("syu", "shu"), ("syo", "sho"),
            ("tya", "cha"), ("tyu", "chu"), ("tyo", "cho"),
            ("zya", "ja"), ("jya", "ja"),
            ("zyu", "ju"), ("jyu", "ju"),
            ("zyo", "jo"), ("jyo", "jo"),
            ("sci", "shi"), ("ci", "chi"),
            ("si", "shi"), ("ti", "chi"), ("tu", "tsu"), ("zi", "ji"),
            ("wo", "o")
        ]
        for (from, to) in replacements {
            text = text.replacingOccurrences(of: from, with: to)
        }

        // "hu" non deve toccare "shu" o "chu".
        text = text.replacingOccurrences(of: "(?<![sc])hu", with: "fu", options: .regularExpression)

        // Vocali lunghe ridotte.
        text = text.replacingOccurrences(of: "ou", with: "o")
        text = text.replacingOccurrences(of: "oo", with: "o")
        text = text.replacingOccurrences(of: "uu", with: "u")
        return text
    }
}
