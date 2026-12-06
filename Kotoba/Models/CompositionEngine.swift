import Foundation
import SwiftData

// Come una frase può essere usata in questo momento.
enum CompositionMode: String, Sendable {
    case ready          // tutti i pezzi ci sono: si può comporre
    case needsPiece     // le parole ci sono, manca una particella/parola nuova
    case needsWord      // manca un nome, un verbo o un aggettivo
    case reactionOnly   // solo interiezioni: non è una frase
    case empty          // niente carte utilizzabili
}

// Un mattone: un segmento di una carta, con il suo tipo.
struct CompositionPart: Identifiable, Hashable {
    let id: String
    let cardID: UUID
    let segment: Segment
    let cardRomaji: String
    let cardKana: String
    let cardTranslation: String
    let situation: Int?
    let recognitionBox: Int

    var romaji: String { segment.romaji }
    var kana: String { segment.kana }
    var significato: String {
        let meaning = segment.meaningIT.trimmingCharacters(in: .whitespacesAndNewlines)
        return meaning.isEmpty ? cardTranslation : meaning
    }
    var tipo: String { segment.tipo ?? "espressione" }
}

// Una frase possibile, già riempita o con una sola cosa che manca.
struct CompositionRecipe: Identifiable {
    let frame: SentenceFrame
    let parts: [CompositionPart]
    let knownPieces: [StagePiece]
    let newPiece: StagePiece?
    let mode: CompositionMode
    let missingSlot: FrameSlot?
    let suggestedWord: SlotWord?
    let note: String

    var id: String { frame.id }
    var ready: Bool { mode == .ready }

    var romaji: String {
        FrameRenderer.fill(frame.schema, values: parts.map(\.romaji))
    }

    var kana: String {
        FrameRenderer.fill(frame.kanaTemplate, values: parts.map(\.kana))
    }

    var italian: String {
        FrameRenderer.fill(frame.italiano, values: parts.map(\.significato))
    }

    var missingTitle: String? {
        if let newPiece {
            return "Manca «\(newPiece.kana)» — \(newPiece.descrizione)"
        }
        if let missingSlot, let suggestedWord {
            return "Manca un \(missingSlot.tipo): «\(suggestedWord.romaji)» (\(suggestedWord.kana)) — \(suggestedWord.significato)"
        }
        return nil
    }
}

enum CompositionEngine {
    private static let slotTypes = ["sostantivo", "verbo", "aggettivo"]
    private static let simpleParticles: Set<String> = ["は", "が", "を", "に", "へ", "の", "で", "と", "も", "か"]

    // Tutti i mattoni disponibili: un segmento per volta, non la carta intera.
    static func ingredients(cards: [Card]) -> [CompositionPart] {
        var parts: [CompositionPart] = []
        for card in cards where card.isIntroduced && !card.isSuspended {
            for (index, segment) in card.segments.enumerated() {
                guard let tipo = segment.tipo, slotTypes.contains(tipo) else { continue }
                guard !simpleParticles.contains(segment.kana) else { continue }
                parts.append(
                    CompositionPart(
                        id: "\(card.id.uuidString)-\(index)",
                        cardID: card.id,
                        segment: segment,
                        cardRomaji: card.romaji,
                        cardKana: card.kana,
                        cardTranslation: card.translationIT,
                        situation: card.situazione,
                        recognitionBox: card.recognitionBox
                    )
                )
            }
        }
        return parts
    }

    // Le interiezioni non sono mattoni: sono reazioni, e vanno mostrate a parte.
    static func reactions(cards: [Card]) -> [Card] {
        cards
            .filter { card in
                guard card.isIntroduced, !card.isSuspended else { return false }
                if card.segments.isEmpty {
                    // Le carte del Banco non hanno segmenti: per ora sono
                    // reazioni/espressioni, non mattoni da schema.
                    return card.origine == CardOrigin.banco.rawValue
                }
                let types = card.segments.compactMap(\.tipo)
                return !types.isEmpty && types.allSatisfy {
                    $0 == "interiezione" || $0 == "espressione"
                }
            }
            .sorted { ($0.recognitionBox, $0.createdAt) > ($1.recognitionBox, $1.createdAt) }
            .prefix(8)
            .map { $0 }
    }

    static func recipes(
        cards: [Card],
        pieces: [Piece],
        sentenceTries: [SentenceTry] = [],
        now: Date = .now,
        limit: Int = 8
    ) -> [CompositionRecipe] {
        let parts = ingredients(cards: cards)
        // Solo interiezioni: niente da comporre, le reazioni restano a parte.
        guard !parts.isEmpty else { return [] }

        let known = Set(pieces.map(\.id))
        let ownedKana = Set(cards.flatMap(\.segments).map(\.kana))
        var result: [CompositionRecipe] = []
        _ = sentenceTries
        _ = now

        // Gli schemi sono tutti visibili: lo stadio guida il pezzo nuovo, non
        // nasconde la frase. Un principiante deve vedere cosa può diventare.
        for frame in FrameCatalog.frames(upTo: 6) {
            var usedCardIDs = Set<UUID>()
            var chosen: [CompositionPart] = []
            var missing: FrameSlot?

            for slot in frame.slots {
                let candidates = parts
                    .filter { $0.tipo == slot.tipo && !usedCardIDs.contains($0.cardID) }
                    .sorted { rank($0, target: chosen.last?.situation) > rank($1, target: chosen.last?.situation) }
                if let pick = candidates.first {
                    chosen.append(pick)
                    usedCardIDs.insert(pick.cardID)
                } else {
                    missing = slot
                    break
                }
            }

            if let missing {
                // Se non c'è nemmeno un mattone, non è "manca una parola":
                // è una frase che non possiamo ancora proporre.
                guard !chosen.isEmpty else { continue }
                guard let word = FrameCatalog.vocabulary.first(where: {
                    $0.tipo == missing.tipo && !ownedKana.contains($0.kana)
                }) else { continue }
                result.append(
                    CompositionRecipe(
                        frame: frame,
                        parts: chosen,
                        knownPieces: [],
                        newPiece: nil,
                        mode: .needsWord,
                        missingSlot: missing,
                        suggestedWord: word,
                        note: "Aggiungi «\(word.romaji)» e questa frase diventa possibile."
                    )
                )
                continue
            }

            let required = frame.requiredPieces
            let missingPiece = required.first { !known.contains($0.id) }
            let mode: CompositionMode = missingPiece == nil ? .ready : .needsPiece
            result.append(
                CompositionRecipe(
                    frame: frame,
                    parts: chosen,
                    knownPieces: required.filter { known.contains($0.id) },
                    newPiece: missingPiece,
                    mode: mode,
                    missingSlot: nil,
                    suggestedWord: nil,
                    note: missingPiece == nil
                        ? frame.nota
                        : "Questa frase insegna «\(missingPiece?.kana ?? "")»: un pezzo in più, una frase in più."
                )
            )
        }

        return result
            .sorted {
                let left = priority($0)
                let right = priority($1)
                if left.0 != right.0 { return left.0 < right.0 }
                if left.1 != right.1 { return left.1 < right.1 }
                return left.2 < right.2
            }
            .prefix(limit)
            .map { $0 }
    }

    static func currentStage(sentenceTries: [SentenceTry], now: Date = .now) -> Int {
        let completed = sentenceTries.filter {
            $0.salvataCardID != nil && ($0.esito == "ok" || $0.esito == "quasi")
        }.count
        return min(6, max(1, completed + 1))
    }

    private static func rank(_ part: CompositionPart, target: Int?) -> Int {
        var score = part.recognitionBox * 2
        if let target, part.situation == target { score += 3 }
        return score
    }

    private static func priority(_ recipe: CompositionRecipe) -> (Int, Int, Int) {
        let modeOrder: Int
        switch recipe.mode {
        case .ready: modeOrder = 0
        case .needsPiece: modeOrder = 1
        case .needsWord: modeOrder = 2
        case .reactionOnly: modeOrder = 3
        case .empty: modeOrder = 4
        }
        let situations = recipe.parts.compactMap(\.situation)
        let sameSituation = situations.count == recipe.parts.count
            && situations.count > 1
            && Set(situations).count == 1
        return (modeOrder, sameSituation ? 0 : 1, recipe.frame.livello)
    }
}

enum FrameRenderer {
    static func fill(_ template: String, values: [String]) -> String {
        var result = template
        for value in values {
            for placeholder in ["[N]", "[V]", "[Adj]"] where result.contains(placeholder) {
                if let range = result.range(of: placeholder) {
                    result.replaceSubrange(range, with: value)
                }
                break
            }
        }
        return result
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
