import Foundation

/// Sceglie le espressioni da servire evitando di ripetere sempre le stesse.
///
/// Tiene in `UserDefaults` l'ultima volta che ogni espressione è stata servita
/// (al massimo 60 voci, finestra di 14 giorni) e ordina il pool dalla meno
/// recente alla più recente. Le espressioni mai viste vengono per prime, quindi
/// una sessione non riparte quasi mai dalle stesse tre domande.
@MainActor
final class ContentScheduler {
    static let shared = ContentScheduler()

    struct Served: Codable, Equatable {
        let key: String
        let date: Date
    }

    private let defaults: UserDefaults
    private let storageKey = "content.recentItems"
    private let maxItems = 60
    private let windowDays = 14

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Chiavi servite nella finestra recente.
    func recentKeys(now: Date = .now) -> Set<String> {
        Set(lastSeen(now: now).keys)
    }

    /// Registra le espressioni appena servite.
    func markServed(_ keys: [String], at date: Date = .now) {
        guard !keys.isEmpty else { return }
        var items = dated(now: date)
        let keysSet = Set(keys)
        items.removeAll { keysSet.contains($0.key) }
        items.append(contentsOf: keys.map { Served(key: $0, date: date) })
        items.sort { $0.date > $1.date }
        if items.count > maxItems { items = Array(items.prefix(maxItems)) }
        save(items)
    }

    /// Ordina il pool: prima le espressioni mai servite, poi quelle viste meno
    /// di recente. Mette in testa una espressione del livello richiesto, così la
    /// difficoltà sale insieme alla varietà.
    func prioritized(
        _ pool: [BancoExpression],
        count: Int,
        level: Int,
        now: Date = .now
    ) -> [BancoExpression] {
        guard count > 0, !pool.isEmpty else { return [] }
        let seen = lastSeen(now: now)
        let ordered = pool.sorted { lhs, rhs in
            let left = seen[lhs.romaji] ?? .distantPast
            let right = seen[rhs.romaji] ?? .distantPast
            if left != right { return left < right }
            return lhs.romaji < rhs.romaji
        }

        guard let targetIndex = ordered.firstIndex(where: { $0.livello == level }),
              targetIndex != 0
        else {
            return Array(ordered.prefix(count))
        }

        var promoted = ordered
        let target = promoted.remove(at: targetIndex)
        promoted.insert(target, at: 0)
        return Array(promoted.prefix(count))
    }

    // MARK: - Persistenza

    private func lastSeen(now: Date) -> [String: Date] {
        var result: [String: Date] = [:]
        for item in dated(now: now) {
            if let existing = result[item.key], existing >= item.date { continue }
            result[item.key] = item.date
        }
        return result
    }

    private func dated(now: Date) -> [Served] {
        let cutoff = now.addingTimeInterval(-Double(windowDays) * 86_400)
        let all = load()
        let live = all.filter { $0.date >= cutoff }
        if live.count != all.count { save(live) }
        return live.sorted { $0.date > $1.date }
    }

    private func load() -> [Served] {
        guard let data = defaults.data(forKey: storageKey),
              let items = try? JSONDecoder().decode([Served].self, from: data)
        else { return [] }
        return items
    }

    private func save(_ items: [Served]) {
        guard let data = try? JSONEncoder().encode(items) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
