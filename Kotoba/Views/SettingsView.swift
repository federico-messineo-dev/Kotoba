import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.createdAt) private var cards: [Card]

    private enum Field: Hashable {
        case model, endpoint, key, fishKey
    }

    @FocusState private var focusedField: Field?

    @AppStorage("showKana") private var showKana = true
    @AppStorage("showKanji") private var showKanji = false
    @AppStorage("appAppearance") private var appAppearance = "system"
    @AppStorage("aiProvider") private var aiProvider = AIProvider.deepSeek.rawValue
    @AppStorage("deepSeekModel") private var deepSeekModel = DeepSeekConfig.model
    @AppStorage("deepSeekEndpoint") private var deepSeekEndpoint = DeepSeekConfig.endpoint.absoluteString
    @AppStorage("notificationEnabled") private var notificationEnabled = false
    @AppStorage("notificationHour") private var notificationHour = 8
    @AppStorage("notificationMinute") private var notificationMinute = 0
    @AppStorage("quizNotificationFrequency") private var quizFrequencyRaw = NotificationFrequency.normal.rawValue

    private var currentProvider: AIProvider {
        AIProvider(rawValue: aiProvider) ?? .deepSeek
    }
    @AppStorage("phraseNotificationFrequency") private var phraseFrequencyRaw = NotificationFrequency.normal.rawValue
    @AppStorage("backupReminderEnabled") private var backupReminderEnabled = true
    @AppStorage("backupReminderHour") private var backupReminderHour = 20
    @AppStorage("backupReminderMinute") private var backupReminderMinute = 0
    @AppStorage("fishEnabled") private var fishEnabled = false
    @AppStorage("fishModel") private var fishModel = FishConfig.defaultModel
    @AppStorage("fishReferenceID") private var fishReferenceID = ""
    @AppStorage("fishEndpoint") private var fishEndpoint = FishConfig.defaultEndpoint.absoluteString

    @State private var apiKey = ""
    @State private var hasKey = false
    @State private var keyMessage: String?
    @State private var keyIsError = false
    @State private var notificationTime = Calendar.current.date(from: DateComponents(hour: 8, minute: 0)) ?? .now
    @State private var notificationMessage: String?
    @State private var backupReminderTime = Calendar.current.date(from: DateComponents(hour: 20, minute: 0)) ?? .now
    @State private var backupReminderMessage: String?
    @State private var deletedCards: [DeletedCardsStore.Record] = []
    @State private var isExporting = false
    @State private var exportDocument = KotobaBackupDocument(cards: [])
    @State private var isImporting = false
    @State private var backupMessage: String?
    @State private var showResetConfirmation = false
    @State private var fishKey = ""
    @State private var hasFishKey = false
    @State private var fishMessage: String?
    @State private var fishIsError = false
    @State private var testingConnection = false
    @State private var connectionMessage: String?
    @State private var connectionIsError = false
    @StateObject private var previewSpeech = SpeechService()

    var body: some View {
        NavigationStack {
            Form {
                Section("Aspetto") {
                    Picker("Tema", selection: $appAppearance) {
                        Text("Sistema").tag("system")
                        Text("Chiaro").tag("light")
                        Text("Scuro").tag("dark")
                    }
                    .pickerStyle(.segmented)
                    Toggle("Mostra kana", isOn: $showKana)
                    Toggle("Mostra kanji", isOn: $showKanji)
                }

                Section("Ripasso") {
                    Text("Puoi introdurre tutte le carte nuove che vuoi, anche più di una al giorno.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }

                Section("Notifiche") {
                    Picker("Quiz lampo", selection: $quizFrequencyRaw) {
                        ForEach(NotificationFrequency.allCases) { frequency in
                            Text(frequency.label).tag(frequency.rawValue)
                        }
                    }
                    Picker("Frase del giorno", selection: $phraseFrequencyRaw) {
                        ForEach(NotificationFrequency.allCases) { frequency in
                            Text(frequency.label).tag(frequency.rawValue)
                        }
                    }
                    Button("Riprogramma le notifiche") {
                        Task { await scheduleNotifications() }
                    }
                    if let notificationMessage {
                        Text(notificationMessage)
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    Text("Finestra mobile di 7 giorni, orari tra le 10 e le 21, al massimo 3 al giorno e almeno 3 ore di distanza. Il quiz apre il Ripasso; frase, storie, parole e ripasso ruotano nei contenuti e aprono la sezione Allenati.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }

                Section("Backup automatico") {
                    if let lastBackup = BackupService.lastBackupDate {
                        LabeledContent("Ultimo backup", value: lastBackup.formatted(date: .abbreviated, time: .shortened))
                    } else {
                        Text("Il primo backup parte all'apertura dell'app.")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    Text("Locale, senza cloud: JSON in Documents/Kotoba Backups, conservato 30 giorni. Parte da solo all'apertura, al ritorno in primo piano e prima di ogni cancellazione.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                    if let error = BackupService.lastError {
                        Text("Ultimo errore: \(error)")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.review)
                    }
                }

                Section("Promemoria backup") {
                    Toggle("Promemoria settimanale", isOn: $backupReminderEnabled)
                    if backupReminderEnabled {
                        DatePicker("Domenica alle", selection: $backupReminderTime, displayedComponents: .hourAndMinute)
                    }
                    if let backupReminderMessage {
                        Text(backupReminderMessage)
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    Text("Una notifica locale la domenica: aprila per far partire il backup automatico.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }

                Section("Intelligenza artificiale") {
                    Picker("Provider", selection: $aiProvider) {
                        ForEach(AIProvider.allCases) { provider in
                            Text(provider.title).tag(provider.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: aiProvider) { _, newValue in
                        guard let provider = AIProvider(rawValue: newValue) else { return }
                        let endpoints = Set(AIProvider.allCases.map(\.defaultEndpoint))
                        if endpoints.contains(deepSeekEndpoint) {
                            deepSeekEndpoint = provider.defaultEndpoint
                        }
                        let models = Set(AIProvider.allCases.map(\.defaultModel))
                        if models.contains(deepSeekModel) {
                            deepSeekModel = provider.defaultModel
                        }
                        apiKey = ""
                        keyMessage = nil
                        hasKey = KeychainStore.forProvider(provider).hasKey
                    }

                    Text(currentProvider.hint)
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)

                    LabeledContent("Modello", value: deepSeekModel)
                    TextField("Modello", text: $deepSeekModel)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .model)
                        .submitLabel(.done)
                        .onSubmit { focusedField = nil }
                    TextField("Endpoint", text: $deepSeekEndpoint)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .focused($focusedField, equals: .endpoint)
                        .submitLabel(.done)
                        .onSubmit { focusedField = nil }
                    Text("Default: \(currentProvider.defaultModel) · \(currentProvider.defaultEndpoint)")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)

                    if hasKey {
                        LabeledContent(currentProvider.keyLabel, value: "Salvata nel Keychain")
                        Button("Rimuovi chiave", role: .destructive) {
                            deleteKey()
                        }
                    } else {
                        SecureField(currentProvider.keyLabel, text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .key)
                            .submitLabel(.done)
                            .onSubmit { focusedField = nil }

                        Button("Salva chiave") {
                            saveKey()
                        }
                        .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    Button {
                        Task { await testConnection() }
                    } label: {
                        if testingConnection {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("Provo la connessione…")
                            }
                        } else {
                            Label("Prova connessione", systemImage: "antenna.radiowaves.left.and.right")
                        }
                    }
                    .disabled(testingConnection)

                    if let connectionMessage {
                        Text(connectionMessage)
                            .font(.footnote)
                            .foregroundStyle(connectionIsError ? KotobaTheme.review : KotobaTheme.correct)
                    }

                    if let keyMessage {
                        Text(keyMessage)
                            .font(.footnote)
                            .foregroundStyle(keyIsError ? KotobaTheme.review : KotobaTheme.correct)
                    }

                    Text("La chiave resta nel Keychain di questo iPhone e non viene mai mostrata in chiaro.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }

                Section("Fish Audio (voce)") {
                    Toggle("Usa Fish Audio", isOn: $fishEnabled)

                    if fishEnabled {
                        TextField("Modello Fish", text: $fishModel)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .model)
                            .submitLabel(.done)
                            .onSubmit { focusedField = nil }
                        TextField("ID voce Fish", text: $fishReferenceID)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .fishKey)
                            .submitLabel(.done)
                            .onSubmit { focusedField = nil }
                        TextField("Endpoint Fish", text: $fishEndpoint)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .focused($focusedField, equals: .endpoint)
                            .submitLabel(.done)
                            .onSubmit { focusedField = nil }

                        if hasFishKey {
                            LabeledContent("Chiave Fish", value: "Salvata nel Keychain")
                            Button("Rimuovi chiave Fish", role: .destructive) {
                                deleteFishKey()
                            }
                        } else {
                            SecureField("Chiave API Fish", text: $fishKey)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .focused($focusedField, equals: .fishKey)
                                .submitLabel(.done)
                                .onSubmit { focusedField = nil }

                            Button("Salva chiave Fish") {
                                saveFishKey()
                            }
                            .disabled(fishKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }

                        Button("Prova la voce Fish") {
                            previewSpeech.speak(kana: "こんにちは")
                        }
                        .disabled(!hasFishKey)

                        LabeledContent("Ultima voce", value: previewSpeech.lastEngine)
                        if let error = previewSpeech.errorMessage {
                            Text(error)
                                .font(.footnote)
                                .foregroundStyle(KotobaTheme.review)
                        }
                        if let fishMessage {
                            Text(fishMessage)
                                .font(.footnote)
                                .foregroundStyle(fishIsError ? KotobaTheme.review : KotobaTheme.correct)
                        }

                        Text("La voce che scegli qui viene usata anche con il modello gratuito di Fish; se Fish non risponde, l'app usa la voce giapponese di iOS. La chiave resta nel Keychain.")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                }

                Section("Cestino") {
                    if deletedCards.isEmpty {
                        Text("Nessuna carta eliminata.")
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    } else {
                        ForEach(deletedCards) { record in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(record.snapshot.romaji)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(KotobaTheme.primaryText)
                                Text(record.snapshot.translationIT)
                                    .font(.caption)
                                    .foregroundStyle(KotobaTheme.secondaryText)
                                Text("Eliminata il \(record.deletedAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption2)
                                    .foregroundStyle(KotobaTheme.secondaryText)
                                Button("Ripristina") {
                                    restoreDeleted(record)
                                }
                                .buttonStyle(.glass)
                                .tint(KotobaTheme.action)
                            }
                            .padding(.vertical, 4)
                        }
                        Button("Svuota cestino", role: .destructive) {
                            emptyTrash()
                        }
                    }
                    Text("Nessuna carta viene eliminata automaticamente. Le carte eliminate manualmente restano qui 30 giorni e puoi ripristinarle.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }

                Section("Backup e dati") {
                    Button("Esporta JSON") {
                        prepareExport()
                    }
                    Button("Importa JSON") {
                        isImporting = true
                    }
                    Button("Cancella tutti i dati", role: .destructive) {
                        showResetConfirmation = true
                    }
                    if let backupMessage {
                        Text(backupMessage)
                            .font(.footnote)
                            .foregroundStyle(KotobaTheme.secondaryText)
                    }
                    Text("\(cards.count) carte sul dispositivo.")
                        .font(.footnote)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }

                Section("Informazioni") {
                    LabeledContent("Versione", value: "1.1 (v4)")
                }
            }
            .navigationTitle("Impostazioni")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Chiudi") {
                        dismiss()
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Fine") { focusedField = nil }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                hasKey = KeychainStore.forProvider(currentProvider).hasKey
                hasFishKey = KeychainStore.fish.hasKey
                notificationTime = Calendar.current.date(
                    from: DateComponents(hour: notificationHour, minute: notificationMinute)
                ) ?? .now
                backupReminderTime = Calendar.current.date(
                    from: DateComponents(hour: backupReminderHour, minute: backupReminderMinute)
                ) ?? .now
                deletedCards = DeletedCardsStore.load()
                Task { await scheduleBackupReminder() }
            }
            .onChange(of: notificationEnabled) { _, _ in
                Task { await scheduleNotification() }
            }
            .onChange(of: notificationTime) { _, _ in
                Task { await scheduleNotification() }
            }
            .onChange(of: quizFrequencyRaw) { _, _ in
                Task { await scheduleNotifications() }
            }
            .onChange(of: phraseFrequencyRaw) { _, _ in
                Task { await scheduleNotifications() }
            }
            .onChange(of: backupReminderEnabled) { _, _ in
                Task { await scheduleBackupReminder() }
            }
            .onChange(of: backupReminderTime) { _, _ in
                Task { await scheduleBackupReminder() }
            }
            .fileExporter(
                isPresented: $isExporting,
                document: exportDocument,
                contentType: .json,
                defaultFilename: "kotoba-backup"
            ) { result in
                switch result {
                case .success:
                    backupMessage = "Backup esportato."
                case .failure(let error):
                    backupMessage = "Export non riuscito: \(error.localizedDescription)"
                }
            }
            .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
                importBackup(result)
            }
            .alert("Cancellare tutti i dati?", isPresented: $showResetConfirmation) {
                Button("Cancella", role: .destructive) {
                    resetAllData()
                }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("Cancella carte, ripassi, progressi, storie, diario, Cestino e impostazioni di apprendimento da questo iPhone. La chiave API resta nel Keychain. L'operazione non si può annullare.")
            }
        }
    }

    private func testConnection() async {
        testingConnection = true
        connectionMessage = nil
        defer { testingConnection = false }

        let configuration = AIConfiguration.current()
        guard let key = try? KeychainStore.forProvider(configuration.provider).read(),
              !key.isEmpty else {
            connectionIsError = true
            connectionMessage = "Nessuna chiave salvata per \(configuration.provider.title)."
            return
        }

        do {
            var request = URLRequest(url: configuration.endpoint)
            request.httpMethod = "POST"
            request.timeoutInterval = 20
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            let body = configuration.chatBody(
                messages: [
                    ["role": "system", "content": "Rispondi solo con un oggetto json valido: {\"ok\":true}"],
                    ["role": "user", "content": "ping"]
                ],
                maxTokens: 20
            )
            request.httpBody = try JSONSerialization.data(withJSONObject: body)

            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard (200..<300).contains(status) else {
                let detail = String(data: data.prefix(300), encoding: .utf8) ?? "Risposta non leggibile"
                connectionIsError = true
                connectionMessage = "HTTP \(status): \(detail)"
                return
            }
            guard !data.isEmpty else {
                connectionIsError = true
                connectionMessage = "Risposta vuota dal provider."
                return
            }
            connectionIsError = false
            connectionMessage = "Connessione riuscita con \(configuration.provider.title)."
        } catch {
            connectionIsError = true
            connectionMessage = "Connessione non riuscita: \(error.localizedDescription)"
        }
    }

    private func saveKey() {
        do {
            try KeychainStore.forProvider(currentProvider).save(apiKey)
            apiKey = ""
            hasKey = true
            keyIsError = false
            keyMessage = "Chiave salvata nel Keychain."
        } catch {
            keyIsError = true
            keyMessage = error.localizedDescription
        }
    }

    private func deleteKey() {
        do {
            try KeychainStore.forProvider(currentProvider).delete()
            hasKey = false
            keyIsError = false
            keyMessage = "Chiave rimossa."
        } catch {
            keyIsError = true
            keyMessage = error.localizedDescription
        }
    }

    private func saveFishKey() {
        do {
            try KeychainStore.fish.save(fishKey)
            fishKey = ""
            hasFishKey = true
            fishIsError = false
            fishMessage = "Chiave Fish salvata nel Keychain."
            fishEnabled = true
        } catch {
            fishIsError = true
            fishMessage = error.localizedDescription
        }
    }

    private func deleteFishKey() {
        do {
            try KeychainStore.fish.delete()
            hasFishKey = false
            fishEnabled = false
            fishIsError = false
            fishMessage = "Chiave Fish rimossa."
        } catch {
            fishIsError = true
            fishMessage = error.localizedDescription
        }
    }

    private func scheduleNotifications() async {
        let quiz = NotificationFrequency(rawValue: quizFrequencyRaw) ?? .normal
        let phrase = NotificationFrequency(rawValue: phraseFrequencyRaw) ?? .normal
        guard await NotificationService.requestAuthorizationIfNeeded() else {
            notificationMessage = NotificationService.NotificationError.denied.localizedDescription
            return
        }
        do {
            try await NotificationService.schedulePlan(quiz: quiz, phrase: phrase)
            notificationMessage = "Notifiche programmate: quiz \(quiz.label.lowercased()), frase \(phrase.label.lowercased())."
        } catch {
            notificationMessage = error.localizedDescription
        }
    }

    private func scheduleNotification() async {
        if !notificationEnabled {
            NotificationService.cancel()
            notificationMessage = nil
            return
        }
        let components = Calendar.current.dateComponents([.hour, .minute], from: notificationTime)
        notificationHour = components.hour ?? 8
        notificationMinute = components.minute ?? 0
        do {
            try await NotificationService.scheduleDaily(
                hour: notificationHour,
                minute: notificationMinute,
                body: "Apri Kotoba per la tua frase del giorno."
            )
            notificationMessage = "Notifica impostata alle \(String(format: "%02d:%02d", notificationHour, notificationMinute))."
        } catch {
            notificationEnabled = false
            notificationMessage = error.localizedDescription
        }
    }

    private func scheduleBackupReminder() async {
        if !backupReminderEnabled {
            NotificationService.cancelBackupReminder()
            backupReminderMessage = nil
            return
        }
        let components = Calendar.current.dateComponents([.hour, .minute], from: backupReminderTime)
        backupReminderHour = components.hour ?? 20
        backupReminderMinute = components.minute ?? 0
        do {
            try await NotificationService.scheduleBackupReminder(
                hour: backupReminderHour,
                minute: backupReminderMinute
            )
            backupReminderMessage = "Promemoria attivo: domenica alle \(String(format: "%02d:%02d", backupReminderHour, backupReminderMinute))."
        } catch {
            backupReminderEnabled = false
            backupReminderMessage = error.localizedDescription
        }
    }

    private func restoreDeleted(_ record: DeletedCardsStore.Record) {
        do {
            try DeletedCardsStore.restore(record, context: modelContext)
            deletedCards = DeletedCardsStore.load()
            backupMessage = "Carta ripristinata."
        } catch {
            backupMessage = "Ripristino non riuscito: \(error.localizedDescription)"
        }
    }

    private func emptyTrash() {
        do {
            try DeletedCardsStore.empty()
            deletedCards = []
            backupMessage = "Cestino svuotato."
        } catch {
            backupMessage = "Non sono riuscito a svuotare il cestino: \(error.localizedDescription)"
        }
    }

    private func prepareExport() {
        do {
            exportDocument = KotobaBackupDocument(backup: try BackupService.makeBackup(context: modelContext))
            isExporting = true
        } catch {
            backupMessage = "Export non riuscito: \(error.localizedDescription)"
        }
    }

    private func importBackup(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing { url.stopAccessingSecurityScopedResource() }
            }
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let backup = try decoder.decode(KotobaBackup.self, from: data)
            guard backup.version <= KotobaBackup.currentVersion else {
                backupMessage = "Backup creato da una versione più nuova di Kotoba."
                return
            }
            let summary = try BackupService.importBackup(backup, context: modelContext)
            backupMessage = "Importate \(summary.cards) carte e \(summary.sentenceTries) frasi."
            deletedCards = DeletedCardsStore.load()
        } catch {
            backupMessage = "Import non riuscito: \(error.localizedDescription)"
        }
    }

    private func resetAllData() {
        do {
            try BackupService.backup(context: modelContext, reason: "pre-reset")
            try BackupService.resetData(context: modelContext)
            deletedCards = []
            backupMessage = "Dati cancellati. Resta solo la chiave API nel Keychain."
        } catch {
            backupMessage = "Reset non riuscito: \(error.localizedDescription)"
        }
    }
}

#Preview {
    SettingsView()
}
