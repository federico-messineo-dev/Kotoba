import Foundation

/// Propone una parola o frase del Banco non ancora in libreria, coerente col
/// livello dell'utente. La scelta è deterministica nello stesso giorno, così la
/// proposta non cambia a ogni apertura.
@MainActor
enum DiscoveryEngine {
    private static let dismissedKey = "discovery.dismissed"

    static func proposal(
        banco: [BancoExpression],
        cards: [Card],
        progress: [BancoProgress],
        level: Int,
        now: Date = .now,
        defaults: UserDefaults = .standard
    ) -> BancoExpression? {
        let ownedRomaji = Set(cards.map(\.romaji))
        let ownedKana = Set(cards.map(\.kana))
        let alreadyMet = Set(
            progress
                .filter { $0.escluso || $0.stato != BancoItemState.notSeen.rawValue }
                .map(\.chiave)
        )
        let dismissed = dismissedKeys(now: now, defaults: defaults)

        let available = banco.filter { expression in
            !expression.isSoundEffect
                && !ownedRomaji.contains(expression.romaji)
                && !ownedKana.contains(expression.kana)
                && !alreadyMet.contains(expression.romaji)
                && !dismissed.contains(expression.romaji)
        }

        let target = min(5, max(1, level + 1))
        let nextLevel = available.filter { $0.livello == target }
        let currentOrBelow = available.filter { $0.livello <= max(1, level) }
        let pool = nextLevel.isEmpty ? currentOrBelow : nextLevel
        guard !pool.isEmpty else { return nil }

        let ordered = pool.sorted { $0.romaji < $1.romaji }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 1
        return ordered[day % ordered.count]
    }

    static func dismiss(
        _ expression: BancoExpression,
        now: Date = .now,
        defaults: UserDefaults = .standard
    ) {
        var dismissed = loadDismissed(defaults: defaults)
        dismissed[expression.romaji] = now
        let cutoff = now.addingTimeInterval(-30 * 86_400)
        dismissed = dismissed.filter { $0.value >= cutoff }
        if let data = try? JSONEncoder().encode(dismissed) {
            defaults.set(data, forKey: dismissedKey)
        }
    }

    private static func dismissedKeys(now: Date, defaults: UserDefaults) -> Set<String> {
        let calendar = Calendar.current
        return Set(
            loadDismissed(defaults: defaults)
                .filter { calendar.isDate($0.value, inSameDayAs: now) }
                .map(\.key)
        )
    }

    private static func loadDismissed(defaults: UserDefaults) -> [String: Date] {
        guard let data = defaults.data(forKey: dismissedKey),
              let decoded = try? JSONDecoder().decode([String: Date].self, from: data)
        else { return [:] }
        return decoded
    }
}
