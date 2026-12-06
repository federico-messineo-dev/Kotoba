# Kotoba

Un'app iOS per imparare il giapponese come lo impari tu: da quello che senti negli anime.
Non è un corso. Non parte da hiragana e kanji. Parti da una frase sentita, la scrivi come
suona, l'app la spiega, e da lì cresce una libreria di espressioni da dire ad alta voce.

## Il problema che risolve

Chi impara a orecchio riconosce molte frasi ma non le produce: non sa dire nel momento giusto
quello che ha sentito mille volte. Kotoba organizza il lavoro su due assi separati, riconoscere
e produrre, e mette il gioco sul secondo: prima provi a dirlo, poi ascolti la risposta.

È pensato per chi non legge kana: tutto si legge e si scrive in romaji. Kana e kanji restano
disponibili, non obbligatori.

## Come funziona, in breve

1. **Cattura.** Scrivi una frase come l'hai sentita, anche sbagliata, anche con spazi sbagliati.
   L'IA di DeepSeek la ricostruisce: romaji corretto, kana per la voce, kanji, traduzione,
   traduzione letterale, registro, parola per parola e 2–3 esempi in contesti diversi.
2. **Conferma.** La carta si salva solo dopo che l'hai ascoltata e riconosciuta come giusta.
3. **Oggi.** La frase del giorno, le carte da introdurre, i ripassi dovuti.
4. **Allenati.** Dillo (dici la frase in italiano), Ripasso con due assi indipendenti, Quiz,
   Componi (frasi di senso compiuto con le parole che conosci), L'ultimo vagone, Storie, Diario.
5. **Crescita.** Un solo livello da 1 a 6 che non scende. Ogni sessione si chiude con un
   riepilogo: cosa hai fatto, cosa ti manca, il livello raggiunto.
6. **Composizione.** Quando le tue parole non bastano, l'app propone il pezzo che manca: un
   finale (ね, よ, か), una particella, uno schema come `[N] o kudasai`. Un pezzo nuovo alla volta.

## Scelte di prodotto

- **Romaji prima di tutto.** Il testo principale è in romaji, in grande. Kana sotto, kanji
  dietro un tocco. I quiz usano audio e romaji.
- **Ascolto obbligatorio.** La voce legge sempre il kana, mai il romaji: è il motivo per cui
  il kana è un dato serio e si conferma prima di salvare.
- **Niente punteggi, niente streak.** Un livello, una scheda di chiusura, la calma.
- **Tutto sul dispositivo.** Nessun login, nessun cloud, nessun servizio esterno oltre all'IA
  che configuri tu. La chiave API vive nel Keychain.

## Stato

- Versione 0.10, iOS 27, Swift 6, SwiftUI con SwiftData.
- 99 test in 22 suite (`xcodebuild test`).
- Cinque modelli SwiftData: carte, voci del Banco, risposte del quiz, pezzi di frase, tentativi di frase.

## Struttura del progetto

```
Kotoba/
  API/        client DeepSeek, provider, Keychain, voce, riconoscimento
  Models/     SwiftData, motori (SRS, composizione, progressione, pattern)
  Views/      le schermate
  Design/     tema, componenti, badge, animazioni
  Resources/  banco, stadi, schemi di frase, font, colori
KotobaTests/  test unitari dei motori
project.yml   definizione del progetto Xcode (XcodeGen)
```

Il progetto Xcode si rigenera con `xcodegen generate` dopo ogni file nuovo: `project.yml` è la
fonte di verità, non il `.xcodeproj`.

## Requisiti e avvio

- Xcode 27 o superiore, iOS 27 sul dispositivo.
- XcodeGen per rigenerare il progetto.
- In Impostazioni: la chiave dell'API DeepSeek (o di un router compatibile OpenAI) e,
  se vuoi, un endpoint alternativo.

Per caricare sull'iPhone serve un account Apple; con l'account gratuito l'app scade dopo sette
giorni e va reinstallata da Xcode.

## Privacità

Le frasi che scrivi restano sul dispositivo e, quando premi "Spiega", viaggiano verso l'API che
hai scelto. Non c'è telemetria, non ci sono account. Il file `PrivacyInfo.xcprivacy` descrive
cosa l'app usa.

## Font

Inter, JetBrains Mono, Lustria e Noto Serif JP, tutti con licenza SIL Open Font License 1.1.
Le licenze sono in `Kotoba/Resources/Fonts/`.
