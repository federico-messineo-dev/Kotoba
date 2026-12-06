import Foundation

// 18 scenari di conversazione, tre per livello. Il livello 1 è la
// sopravvivenza; il 6 è una discussione normale. Non si sbloccano a forza:
// il profilo sceglie il livello e, quando sei pronto, propone una sfida +1.
// I testi giapponesi sono volutamente semplici e in romaji-first.

struct ConversationScenario: Identifiable, Codable, Hashable {
    let id: String
    let level: Int
    let domain: String
    let title: String
    let setting: String
    let partner: String
    let goal: String
    let register: String
    let maxTurns: Int
    let openingKana: String
    let openingRomaji: String
    let openingItaliano: String
    let targetPatterns: [String]
    let targetExpressions: [String]
    let aiInstruction: String

    var difficulty: Double { ItemDifficulty.scenario(self) }
}

enum ConversationCatalog {
    static let all: [ConversationScenario] = [
        // MARK: Livello 1 — sopravvivenza
        ConversationScenario(
            id: "konbini",
            level: 1, domain: "sopravvivenza",
            title: "Al konbini",
            setting: "Un konbini, sera. Devi comprare un onigiri.",
            partner: "Commesso",
            goal: "Compra un onigiri e paga.",
            register: "educato",
            maxTurns: 3,
            openingKana: "いらっしゃいませ！なにかおさがしていますか？",
            openingRomaji: "irasshaimase! nanika o sagashite imasu ka?",
            openingItaliano: "Benvenuto! Cerca qualcosa?",
            targetPatterns: ["kore o kudasai", "ikura desu ka"],
            targetExpressions: ["onigiri", "ikura", "arigatou gozaimasu"],
            aiInstruction: "Fai il commesso gentile; una frase breve per turno; non spiegare la grammatica."
        ),
        ConversationScenario(
            id: "station",
            level: 1, domain: "sopravvivenza",
            title: "Alla stazione",
            setting: "Fuori da una stazione, non trovi la metro.",
            partner: "Passante",
            goal: "Chiedi dove è la metro e ringrazia.",
            register: "educato",
            maxTurns: 3,
            openingKana: "すみません、なにかおこまりですか？",
            openingRomaji: "sumimasen, nanika okomari desu ka?",
            openingItaliano: "Scusi, ha bisogno?",
            targetPatterns: ["wa doko desu ka", "arigatou gozaimasu"],
            targetExpressions: ["chikatetsu", "migi", "massugu"],
            aiInstruction: "Fai un passante disponibile; dai indicazioni semplici; non usare keigo difficile."
        ),
        ConversationScenario(
            id: "restaurant",
            level: 1, domain: "sopravvivenza",
            title: "Al ristorante",
            setting: "Un piccolo ristorante di ramen. Il cameriere ti chiede cosa vuoi.",
            partner: "Cameriere",
            goal: "Ordina un ramen e chiedi il conto.",
            register: "educato",
            maxTurns: 3,
            openingKana: "いらっしゃいませ！なにになさいますか？",
            openingRomaji: "irasshaimase! nani ni nasaimasu ka?",
            openingItaliano: "Benvenuto! Cosa prende?",
            targetPatterns: ["o onegaishimasu", "okaikei onegaishimasu"],
            targetExpressions: ["ramen", "mizu", "okaikei"],
            aiInstruction: "Fai il cameriere; accetta l'ordine; porta il conto solo se te lo chiede."
        ),

        // MARK: Livello 2 — routine
        ConversationScenario(
            id: "weekend",
            level: 2, domain: "routine",
            title: "Il fine settimana",
            setting: "Lunedì mattina, un conoscente ti chiede del weekend.",
            partner: "Conoscente",
            goal: "Racconta una cosa che hai fatto e chiedi a lui.",
            register: "neutro",
            maxTurns: 3,
            openingKana: "しゅうまつ、なにをしましたか？",
            openingRomaji: "shuumatsu, nani o shimashita ka?",
            openingItaliano: "Cosa hai fatto nel fine settimana?",
            targetPatterns: ["o mimashita", "ni ikimashita"],
            targetExpressions: ["eiga", "tomo", "yoku nemashita"],
            aiInstruction: "Fai un conoscente curioso; rispondi con una frase semplice; non correggere in modo severo."
        ),
        ConversationScenario(
            id: "morning",
            level: 2, domain: "routine",
            title: "La mattina",
            setting: "In cucina, parli della tua giornata con un amico.",
            partner: "Amico",
            goal: "Di' a che ora ti svegli e quando inizi a lavorare.",
            register: "confidenziale",
            maxTurns: 3,
            openingKana: "あさ、なんじにおきる？",
            openingRomaji: "asa, nanji ni okiru?",
            openingItaliano: "A che ora ti svegli la mattina?",
            targetPatterns: ["ni okimasu", "kara desu"],
            targetExpressions: ["asa", "shigoto", "hayai"],
            aiInstruction: "Parla come un amico; frasi corte; puoi fare una domanda di seguito."
        ),
        ConversationScenario(
            id: "shopping",
            level: 2, domain: "routine",
            title: "Un regalo",
            setting: "Un negozio di oggetti. Cerchi un regalo.",
            partner: "Commessa",
            goal: "Chiedi il prezzo e scegli un oggetto.",
            register: "educato",
            maxTurns: 4,
            openingKana: "いらっしゃいませ。なにかおさがしですか？",
            openingRomaji: "irasshaimase. nanika osagashi desu ka?",
            openingItaliano: "Benvenuto. Cerca qualcosa?",
            targetPatterns: ["wa ikura desu ka", "ni shimasu"],
            targetExpressions: ["purezento", "takai", "ookii"],
            aiInstruction: "Fai la commessa paziente; dai un prezzo; non suggerire troppo."
        ),

        // MARK: Livello 3 — small talk
        ConversationScenario(
            id: "hobby",
            level: 3, domain: "small talk",
            title: "Gli hobby",
            setting: "Una pausa caffè con un collega giovane.",
            partner: "Collega",
            goal: "Parla di un hobby e chiedi del suo.",
            register: "neutro",
            maxTurns: 4,
            openingKana: "しゅみはなんですか？",
            openingRomaji: "shumi wa nan desu ka?",
            openingItaliano: "Qual è il tuo hobby?",
            targetPatterns: ["koto ga suki desu", "wa tanoshii desu"],
            targetExpressions: ["anime", "ongaku", "miru"],
            aiInstruction: "Fai un collega tranquillo; usa frasi di 6–10 parole; una domanda per turno."
        ),
        ConversationScenario(
            id: "food",
            level: 3, domain: "small talk",
            title: "Cosa ti piace",
            setting: "A cena con un gruppo di amici.",
            partner: "Amico",
            goal: "Di' cosa ti piace e cosa non riesci a mangiare.",
            register: "confidenziale",
            maxTurns: 4,
            openingKana: "なにがすき？",
            openingRomaji: "nani ga suki?",
            openingItaliano: "Cosa ti piace?",
            targetPatterns: ["ga suki", "wa nigate"],
            targetExpressions: ["sushi", "karai", "amai"],
            aiInstruction: "Fai un amico espansivo; usa un registro casuale; non fare domande troppo difficili."
        ),
        ConversationScenario(
            id: "work",
            level: 3, domain: "small talk",
            title: "Come va il lavoro",
            setting: "Dopo il lavoro, con un collega.",
            partner: "Collega",
            goal: "Di' come va e chiedi come sta lui.",
            register: "neutro",
            maxTurns: 4,
            openingKana: "しごとはどうですか？",
            openingRomaji: "shigoto wa dou desu ka?",
            openingItaliano: "Come va il lavoro?",
            targetPatterns: ["wa taihen desu", "wa tanoshii desu"],
            targetExpressions: ["isl", "mainichi", "chotto"],
            aiInstruction: "Fai un collega stanco ma gentile; risposte brevi; evita il keigo formale."
        ),

        // MARK: Livello 4 — amici e famiglia
        ConversationScenario(
            id: "invite",
            level: 4, domain: "amici e famiglia",
            title: "Weekend insieme",
            setting: "Un messaggio con un amico stretto.",
            partner: "Amico",
            goal: "Invita l'amico a fare qualcosa e accordatevi.",
            register: "confidenziale",
            maxTurns: 4,
            openingKana: "しゅうまつ、ひま？いっしょにいこうよ。",
            openingRomaji: "shuumatsu, hima? issho ni ikou yo.",
            openingItaliano: "Nel weekend sei libero? Andiamo insieme.",
            targetPatterns: ["issho ni ikou", "wa dou"],
            targetExpressions: ["eiga", "gogo", "ii yo"],
            aiInstruction: "Fai un amico entusiasta; usa forme casuali; proponi un'orario semplice."
        ),
        ConversationScenario(
            id: "family",
            level: 4, domain: "amici e famiglia",
            title: "La famiglia",
            setting: "A casa, con un familiare.",
            partner: "Familiare",
            goal: "Parla della famiglia e chiedi notizie.",
            register: "confidenziale",
            maxTurns: 4,
            openingKana: "かぞくはなんにん？おとうさんはげんき？",
            openingRomaji: "kazoku wa nan nin? otousan wa genki?",
            openingItaliano: "Quanti siete in famiglia? Tuo padre sta bene?",
            targetPatterns: ["wa nan nin", "wa genki"],
            targetExpressions: ["kazoku", "chichi", "genki"],
            aiInstruction: "Fai un familiare affettuoso; frasi semplici; puoi usare 'ne' e 'yo'."
        ),
        ConversationScenario(
            id: "tease",
            level: 4, domain: "amici e famiglia",
            title: "Scherzo",
            setting: "Con un amico che stai prendendo in giro.",
            partner: "Amico",
            goal: "Capisci lo scherzo e rispondi senza offenderti.",
            register: "confidenziale",
            maxTurns: 4,
            openingKana: "またやってるの？うそだよ。",
            openingRomaji: "mata yatteru no? uso da yo.",
            openingItaliano: "Ci risiamo? Scherzo.",
            targetPatterns: ["mata", "uso da"],
            targetExpressions: ["bikkuri shita", "mou yamete", "waratta"],
            aiInstruction: "Fai un amico che scherza; tono leggero; se l'utente si confonde, rallenta."
        ),

        // MARK: Livello 5 — strada ed estranei
        ConversationScenario(
            id: "directions",
            level: 5, domain: "strada",
            title: "Chiedere la strada",
            setting: "Un quartiere sconosciuto; devi trovare la stazione.",
            partner: "Passante",
            goal: "Chiedi la strada, capisci le indicazioni e ringrazia.",
            register: "educato",
            maxTurns: 5,
            openingKana: "すみません、みちをおしえてくれませんか？",
            openingRomaji: "sumimasen, michi o oshiete kuremasen ka?",
            openingItaliano: "Scusi, può indicarmi la strada?",
            targetPatterns: ["made onegaishimasu", "wa doko desu ka"],
            targetExpressions: ["migi", "hidari", "massugu"],
            aiInstruction: "Fai un passante gentile; dai indicazioni in due frasi; non usare parole troppo difficili."
        ),
        ConversationScenario(
            id: "neighborhood",
            level: 5, domain: "strada",
            title: "Il quartiere",
            setting: "Parli con un vicino che non conosci.",
            partner: "Vicino",
            goal: "Chiedi com'è la zona e se è tranquilla.",
            register: "educato",
            maxTurns: 5,
            openingKana: "このあたりはしずかですか？",
            openingRomaji: "kono atari wa shizuka desu ka?",
            openingItaliano: "Questa zona è tranquilla?",
            targetPatterns: ["wa shizuka desu", "wa benri desu"],
            targetExpressions: ["kaimono", "eki", "yoru"],
            aiInstruction: "Fai un vicino cordiale; risposte di 2 frasi; correggi solo alla fine."
        ),
        ConversationScenario(
            id: "refusal",
            level: 5, domain: "strada",
            title: "Rifiutare con gentilezza",
            setting: "Qualcuno ti offre qualcosa che non vuoi.",
            partner: "Conoscente",
            goal: "Rifiuta senza offendere e spiega perché.",
            register: "educato",
            maxTurns: 4,
            openingKana: "これ、よかったらどうぞ。",
            openingRomaji: "kore, yokattara douzo.",
            openingItaliano: "Questo, se ti va, prendilo.",
            targetPatterns: ["wa daijoubu desu", "wa enryo shimasu"],
            targetExpressions: ["kekkou desu", "sumimasen", "chotto"],
            aiInstruction: "Fai una persona gentile; accetta un rifiuto; non insistere."
        ),

        // MARK: Livello 6 — discussione normale
        ConversationScenario(
            id: "opinion",
            level: 6, domain: "discussione",
            title: "Un'opinione",
            setting: "Una discussione tranquilla su anime e società.",
            partner: "Amico",
            goal: "Di' la tua opinione e ascolta quella dell'altro.",
            register: "confidenziale",
            maxTurns: 5,
            openingKana: "アニメはにほんでどんどんひろがってるよね。どうおもう？",
            openingRomaji: "anime wa nihon de dondon hirogatteru yo ne. dou omou?",
            openingItaliano: "Gli anime si stanno diffondendo sempre di più in Giappone, vero? Cosa pensi?",
            targetPatterns: ["to omoimasu", "sou kamo"],
            targetExpressions: ["bunka", "wakaru", "tashika ni"],
            aiInstruction: "Fai un amico intelligente; argomenta in 2 frasi; chiedi il perché; non usare keigo."
        ),
        ConversationScenario(
            id: "future",
            level: 6, domain: "discussione",
            title: "Il futuro",
            setting: "Una chiacchierata sul futuro, con un amico.",
            partner: "Amico",
            goal: "Parla di un progetto e chiedi cosa vuole fare l'altro.",
            register: "confidenziale",
            maxTurns: 5,
            openingKana: "これから、なにをしたい？",
            openingRomaji: "kore kara, nani o shitai?",
            openingItaliano: "Cosa vuoi fare d'ora in poi?",
            targetPatterns: ["ga shitai", "tsumori desu"],
            targetExpressions: ["ryokou", "benkyou", "mirai"],
            aiInstruction: "Fai un amico curioso; parla del futuro con frasi semplici; una domanda per turno."
        ),
        ConversationScenario(
            id: "problem",
            level: 6, domain: "discussione",
            title: "Un problema",
            setting: "Un amico ti chiede consiglio su un problema.",
            partner: "Amico",
            goal: "Ascolta, fai una domanda e proponi una soluzione.",
            register: "confidenziale",
            maxTurns: 5,
            openingKana: "もしかして、なにかこまってる？どうすればいいとおもう？",
            openingRomaji: "moshikashite, nanika komatteru? dou sureba ii to omou?",
            openingItaliano: "Per caso hai qualche problema? Cosa pensi sia meglio fare?",
            targetPatterns: ["to omou", "sou sureba ii"],
            targetExpressions: ["jikan", "muzukashii", "ganbatte"],
            aiInstruction: "Fai un amico che ha un problema; sii concreto; non dare lezioni."
        )
    ]

    static func scenarios(for level: Int) -> [ConversationScenario] {
        all.filter { $0.level == level }
    }

    static func next(level: Int, avoiding lastID: String? = nil) -> ConversationScenario {
        let clamped = min(6, max(1, level))
        let pool = scenarios(for: clamped)
        let candidates = pool.filter { $0.id != lastID }
        return (candidates.isEmpty ? pool : candidates).randomElement() ?? all[0]
    }

    static func title(for level: Int) -> String {
        switch level {
        case 1: "Sopravvivenza"
        case 2: "Routine"
        case 3: "Small talk"
        case 4: "Amici e famiglia"
        case 5: "Strada ed estranei"
        default: "Conversazione normale"
        }
    }
}
