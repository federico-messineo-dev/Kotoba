import Foundation
import UserNotifications

enum NotificationService {
    static let identifier = "kotoba.daily"
    static let backupIdentifier = "kotoba.backup"

    enum NotificationError: LocalizedError {
        case denied
        var errorDescription: String? {
            "Notifiche non autorizzate. Attivale in Impostazioni → Kotoba → Notifiche."
        }
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    static func isAuthorized() async -> Bool {
        let status = await authorizationStatus()
        return status == .authorized || status == .provisional || status == .ephemeral
    }

    /// Chiede il permesso solo quando l'utente attiva le notifiche in Impostazioni.
    /// All'avvio non va mai chiamata: altrimenti iOS mostra il prompt da solo.
    static func requestAuthorizationIfNeeded() async -> Bool {
        let status = await authorizationStatus()
        if status == .authorized || status == .provisional || status == .ephemeral {
            return true
        }
        guard status == .notDetermined else { return false }
        return await requestAuthorization()
    }

    static func scheduleDaily(hour: Int, minute: Int, body: String) async throws {
        let center = UNUserNotificationCenter.current()
        let granted = await requestAuthorizationIfNeeded()
        guard granted else { throw NotificationError.denied }
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "Kotoba"
        content.body = body
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        try await center.add(request)
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    // Tappa 3: finestra mobile di 7 giorni, quiz e frase, orari 10–21, max 3/giorno.
    static let planPrefixes = ["kotoba.quiz.", "kotoba.phrase.", "kotoba.story.", "kotoba.word.", "kotoba.review."]

    static func schedulePlan(
        quiz: NotificationFrequency,
        phrase: NotificationFrequency,
        now: Date = .now
    ) async throws {
        let center = UNUserNotificationCenter.current()
        guard await isAuthorized() else { throw NotificationError.denied }

        let pending = await center.pendingNotificationRequests()
        let old = pending.map(\.identifier).filter { id in
            planPrefixes.contains(where: { id.hasPrefix($0) }) || id == identifier
        }
        center.removePendingNotificationRequests(withIdentifiers: old)

        let planned = NotificationPlanner.plan(now: now, quiz: quiz, phrase: phrase)
        for item in planned {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            content.userInfo = ["route": item.route]

            var components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: item.date
            )
            components.second = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try await center.add(UNNotificationRequest(
                identifier: item.id,
                content: content,
                trigger: trigger
            ))
        }
    }

    static func cancelPlan() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter { id in
            planPrefixes.contains(where: { id.hasPrefix($0) }) || id == identifier
        }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    // Promemoria settimanale del backup: domenica all'orario scelto.
    static func scheduleBackupReminder(hour: Int = 20, minute: Int = 0) async throws {
        let center = UNUserNotificationCenter.current()
        guard await isAuthorized() else { throw NotificationError.denied }
        center.removePendingNotificationRequests(withIdentifiers: [backupIdentifier])

        let content = UNMutableNotificationContent()
        content.title = "Kotoba"
        content.body = "È ora del backup: apri Kotoba per salvarlo."
        content.sound = .default
        content.userInfo = ["route": "backup"]

        var components = DateComponents()
        components.weekday = 1
        components.hour = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: backupIdentifier, content: content, trigger: trigger)
        try await center.add(request)
    }

    static func cancelBackupReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [backupIdentifier])
    }
}
