# STATO — Kotoba

Ultimo aggiornamento: 2026-12-06 15:33 Europe/Rome.
Tappa corrente: **v10 — percorso unico, completamenti, libreria, editor, prova provider**.
Build simulatore e device **BUILD SUCCEEDED**, **99 test in 22 suite**, P0 **11/11**, app installata su iPhone 17 Pro Max.

## Fatto (v10)

- **Percorso unico 1–6**: `Models/ProgressionRules.swift` con `KotobaActivity`, `TrainingPlan`, `SessionSummary`, `ProgressionRules` e `ProgressionStore` (chiave `progression.highestLevel.v1`). Il livello mostrato è il massimo raggiunto e non scende.
- **Soglia livello 2 corretta**: in `AbilityEngine` la soglia del livello 2 è 12 (era 20). Dillo alimenta solo la produzione (20% dell’overall), che satura sotto il 100%: con la soglia 20 il solo Dillo non poteva mai salire. Una sessione perfetta di Dillo (6/6) porta overall ~12,5 → livello 2. Dal livello 3 servono anche le altre attività.
- **Livello visibile**: `Design/LevelBadge.swift` in Oggi, Allenati e Profilo.
- **Completamento di sessione**: `Views/SessionCompletionView.swift` con esito (salita/pronto/stabile/massimo), statistiche, debolezza e azioni. Integrato in Dillo, Ripasso, Quiz, L’ultimo vagone, Frasi da ricomporre, Componi, Placement, Ombreggiare, Chat, Storie, Diario, Radio; Conversazione guidata ha il suo riepilogo.
- **Libreria**: `Models/CardSearch.swift` e `Views/LibraryView.swift` con ricerca (romaji/kana/kanji/traduzione/contesto/note), filtri Tutte/Nuove/Dovute/Introdotte/Sospese/Da completare, ordine recenti/vecchie/difficoltà, audio, apertura carta, swipe delete con backup/Cestino.
- **Editor carte**: `Views/CardEditorView.swift` per correggere testi, registro, note e `Segment.tipo`; da `CardDetailView` si apre l’editor e si sospende/riattiva la carta.
- **Provider**: Impostazioni ha “Prova connessione” per DeepSeek/FreeLLMAPI, con endpoint, modello e chiave Keychain separata. FreeLLMAPI resta un router self-hosted: non è configurato.
- **Affidabilità**: `needsCompletion` non segnala carte senza segmenti; i filtri escludono le sospese; test su progressione e ricerca.

## Verifica

- Build simulatore: `** BUILD SUCCEEDED **`; build device: `** BUILD SUCCEEDED **`.
- Test: `** TEST SUCCEEDED **`, **99 test in 22 suite**.
- P0: **11/11** in `.plan-mode/P0-EXEC.yml` (badge, 12 completamenti, 9 test progressione, 3 test libreria, editor, provider, 5 modelli, build, 99 test, install, screenshot).
- Installazione: `it.fredstudio.kotoba`, databaseSequenceNumber 3092, iPhone 17 Pro Max.
- Screenshot: `.plan-mode/screenshots/tappa-v10-oggi.png` (intro dell’app su iPhone; il tutorial copre la schermata Oggi).

## Da fare (P1, su iPhone)

1. Aprire Oggi e Allenati: il badge livello deve essere visibile e aprire il profilo.
2. Finire una sessione di Dillo, Ripasso e Quiz: deve comparire il riepilogo con il livello e la possibilità di continuare.
3. Finire Componi, L’ultimo vagone, Frasi da ricomporre, Placement, Ombreggiare: stesso riepilogo.
4. Aprire Libreria, cercare una parola, filtrare “Da completare”, aprire una carta e correggerne una.
5. Sospendere una carta e verificare che sparisca da Oggi/Ripasso ma resti in Libreria.
6. Impostazioni → Prova connessione con DeepSeek; con FreeLLMAPI solo se il router è avviato e raggiungibile.
7. Chat, Storie, Diario, Radio: “Concludi” deve mostrare il riepilogo.

## Repository

- Primo push su GitHub: `https://github.com/federico-messineo-dev/Kotoba` (pubblico, branch `main`, commit `83e1896`).
- `README.md` descrive l'app per chi arriva; `.gitignore` esclude `.build*`, `DerivedData`, `xcuserdata`.
- Version bump a 0.10 (build 10) in `project.yml`; le licenze OFL dei quattro font sono in `Kotoba/Resources/Fonts/`.

## Blocchi

- Profilo gratuito: scade tra 7 giorni (reinstallare da Xcode resetta il conteggio).
- FreeLLMAPI: richiede router self-hosted, chiavi dei provider e URL LAN raggiungibile dal telefono; non è configurato.
- Screenshot della schermata Oggi senza tutorial non preso: il tutorial compare a ogni avvio; si verifica su iPhone.
- Fish `s2.1-pro` richiede credito; si usa `s2.1-pro-free` con la voce personale.
