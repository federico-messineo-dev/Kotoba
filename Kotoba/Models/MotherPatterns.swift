import Foundation

// Un pattern della "frase madre". Non è una regola grammaticale da studiare:
// è un pezzo che ricorre, con il suo esempio. La logica dei pattern resta
// quella di PatternEngine; qui c'è solo la raccolta dei più utili.
struct MotherPattern: Identifiable, Codable, Hashable {
    let id: String
    let titolo: String
    let struttura: String
    let romaji: String
    let kana: String
    let italiano: String
    let nota: String
}

enum MotherPatterns {
    static let all: [MotherPattern] = [
        MotherPattern(
            id: "desu",
            titolo: "A è B",
            struttura: "~ wa ~ desu",
            romaji: "kore wa mizu desu",
            kana: "これはみずです",
            italiano: "Questo è acqua.",
            nota: "La particella は si legge wa. La frase più semplice per dire come stanno le cose."
        ),
        MotherPattern(
            id: "suki",
            titolo: "Mi piace",
            struttura: "~ ga suki desu",
            romaji: "sushi ga suki desu",
            kana: "すしがすきです",
            italiano: "Mi piace il sushi.",
            nota: "Con が, non con を: la cosa che ti piace è il soggetto."
        ),
        MotherPattern(
            id: "kudasai",
            titolo: "Per favore",
            struttura: "~ o kudasai",
            romaji: "mizu o kudasai",
            kana: "みずをください",
            italiano: "Acqua, per favore.",
            nota: "La forma più diretta per chiedere qualcosa in un negozio."
        ),
        MotherPattern(
            id: "doko",
            titolo: "Dove?",
            struttura: "~ wa doko desu ka",
            romaji: "toire wa doko desu ka",
            kana: "トイレはどこですか",
            italiano: "Dov'è il bagno?",
            nota: "Domanda gentile: か alla fine, tono che sale."
        ),
        MotherPattern(
            id: "ikimasu",
            titolo: "Vado a",
            struttura: "~ ni ikimasu",
            romaji: "gakkou ni ikimasu",
            kana: "がっこうにいきます",
            italiano: "Vado a scuola.",
            nota: "に indica la destinazione; へ è simile e più morbido."
        ),
        MotherPattern(
            id: "shimasu",
            titolo: "Faccio",
            struttura: "~ o shimasu",
            romaji: "shigoto o shimasu",
            kana: "しごとをします",
            italiano: "Faccio il lavoro.",
            nota: "を indica l'oggetto dell'azione."
        ),
        MotherPattern(
            id: "kara",
            titolo: "Da… a…",
            struttura: "~ kara ~ made",
            romaji: "asa kara yoru made",
            kana: "あさからよるまで",
            italiano: "Dalla mattina alla sera.",
            nota: "Due particelle che delimitano un tempo o uno spazio."
        ),
        MotherPattern(
            id: "to-omoimasu",
            titolo: "Penso che",
            struttura: "~ to omoimasu",
            romaji: "sou da to omoimasu",
            kana: "そうだとおもいます",
            italiano: "Penso di sì.",
            nota: "Per esprimere un'opinione senza essere troppo diretti."
        ),
        MotherPattern(
            id: "te-kudasai",
            titolo: "Fammi, per favore",
            struttura: "~ te kudasai",
            romaji: "mou ichido itte kudasai",
            kana: "もういちどいってください",
            italiano: "Ripeti, per favore.",
            nota: "La forma in -te più kudasai è una richiesta gentile."
        ),
        MotherPattern(
            id: "arimasu",
            titolo: "C'è",
            struttura: "~ ga arimasu",
            romaji: "chikai eki ga arimasu",
            kana: "ちかいえきがあります",
            italiano: "C'è una stazione vicina.",
            nota: "Per le cose che esistono; per le persone si usa imasu."
        )
    ]
}
