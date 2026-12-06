import SwiftData
import SwiftUI

// Chiamato da KotobaApp.swift (WindowGroup). Gestisce le 4 tab, l’avvio
// (intro + tutorial), il coach mark, l’help e la manutenzione.
// Legge Card/backup; non modifica i dati.
// Istruzione utente: tutorial a ogni avvio, Oggi iniziale, icona Allenati.
struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var router = AppRouter.shared
    @State private var isMaintaining = false
    @State private var showLaunchFlow = true

    @AppStorage("guide.coachSeen") private var coachSeen = false

    var body: some View {
        TabView(selection: $router.selection) {
            Tab("Oggi", systemImage: "sun.max", value: 0) {
                NavigationStack {
                    TodayView(
                        onStartReview: { router.selection = 1 },
                        onStartCapture: { router.selection = 2 }
                    )
                }
            }
            Tab("Allenati", systemImage: "graduationcap.fill", value: 1) {
                NavigationStack { AllenatiView() }
            }
            Tab("Cattura", systemImage: "plus.circle.fill", value: 2) {
                NavigationStack {
                    CaptureView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                HelpButton()
                            }
                        }
                }
            }
            Tab("Profilo", systemImage: "person.crop.circle", value: 3) {
                NavigationStack { ProfileView() }
            }
        }
        .tint(KotobaTheme.action)
        .sensoryFeedback(.selection, trigger: router.selection)
        .fullScreenCover(isPresented: $showLaunchFlow) {
            LaunchFlowView {
                showLaunchFlow = false
            }
        }
        .overlay(alignment: .bottom) {
            if router.selection == 0 && !coachSeen {
                CoachMarkView { coachSeen = true }
                    .padding(.bottom, 78)
                    .animation(.easeInOut(duration: 0.25), value: coachSeen)
            }
        }
        .onAppear {
            router.selection = 0
            KotobaHaptics.prepare()
        }
        .task { await maintain() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                KotobaHaptics.prepare()
                Task { await maintain() }
            }
        }
    }

    // Backup automatico e promemoria. Nessuna eliminazione automatica: le carte
    // restano finché non le elimini tu. Al primo avvio dopo questo aggiornamento
    // ripristino una volta le carte finite nel Cestino prima del fix.
    @MainActor
    private func maintain() async {
        guard !isMaintaining else { return }
        isMaintaining = true
        defer { isMaintaining = false }

        do {
            let cards = try modelContext.fetch(FetchDescriptor<Card>())
            try BackupService.backup(cards: cards, reason: "apertura")
        } catch {
            // Non blocca l'app; l'ultimo errore resta leggibile in Impostazioni.
        }
        restoreDeletedCardsOnce()
        await scheduleBackupReminderIfEnabled()
        await scheduleNotificationPlanIfEnabled()
    }

    @MainActor
    private func restoreDeletedCardsOnce() {
        let key = "v3.didRestoreDeletedCardsOnce"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let records = DeletedCardsStore.load()
        for record in records {
            try? DeletedCardsStore.restore(record, context: modelContext)
        }
        UserDefaults.standard.set(true, forKey: key)
    }

    @MainActor
    private func scheduleNotificationPlanIfEnabled() async {
        let defaults = UserDefaults.standard
        let quiz = NotificationFrequency(
            rawValue: defaults.string(forKey: "quizNotificationFrequency") ?? ""
        ) ?? .normal
        let phrase = NotificationFrequency(
            rawValue: defaults.string(forKey: "phraseNotificationFrequency") ?? ""
        ) ?? .normal
        try? await NotificationService.schedulePlan(quiz: quiz, phrase: phrase)
    }

    @MainActor
    private func scheduleBackupReminderIfEnabled() async {
        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: "backupReminderEnabled") as? Bool ?? true
        guard enabled else { return }
        let hour = defaults.object(forKey: "backupReminderHour") as? Int ?? 20
        let minute = defaults.object(forKey: "backupReminderMinute") as? Int ?? 0
        try? await NotificationService.scheduleBackupReminder(hour: hour, minute: minute)
    }
}

#Preview {
    RootTabView()
}
