import Foundation

// Controllo locale prima di chiamare l'IA: l'utente non deve poter usare
// una particella che lo schema non prevede (per esempio は in "[N] desu").
enum CompositionValidator {
    private static let particles: Set<String> = [
        "wa", "ga", "o", "ni", "no", "de", "to", "mo", "ka", "ne", "yo",
        "ha", "he", "wo"
    ]

    static func problems(phrase: String, recipe: CompositionRecipe) -> [String] {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return ["Scrivi la frase."] }
        guard recipe.mode != .needsWord else {
            return ["Prima aggiungi la parola che manca."]
        }

        var allowed = recipe.frame.fixedTokens
        allowed.append(contentsOf: recipe.parts.map(\.romaji))
        if let newPiece = recipe.newPiece {
            allowed.append(newPiece.id)
        }
        let allowedSet = Set(allowed.map(normalized))

        var problems: [String] = []
        let tokens = trimmed.split(whereSeparator: { $0.isWhitespace || $0.isNewline })
        for token in tokens {
            let word = normalized(String(token))
            if particles.contains(word), !allowedSet.contains(word) {
                problems.append("«\(token)» non serve in questa frase: lo schema è \(recipe.frame.schema).")
            }
        }
        return problems
    }

    private static func normalized(_ text: String) -> String {
        RomajiNormalizer.normalize(text)
    }
}
