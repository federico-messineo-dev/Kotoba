import Foundation
import Testing
@testable import Kotoba

@Suite("Content scheduler")
@MainActor
struct ContentSchedulerTests {
    private func makeScheduler() -> ContentScheduler {
        let name = "content.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return ContentScheduler(defaults: defaults)
    }

    private var levelOnePool: [BancoExpression] {
        BancoStore.all.filter { $0.livello <= 1 && !$0.isSoundEffect }
    }

    @Test func servedExpressionsAreNotTheFirstOnesAgain() {
        let scheduler = makeScheduler()
        let pool = levelOnePool
        let first = Array(pool.prefix(3)).map(\.romaji)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        scheduler.markServed(first, at: start)

        let next = scheduler.prioritized(pool, count: 3, level: 1, now: start.addingTimeInterval(60))
        let nextKeys = Set(next.map(\.romaji))
        #expect(next.count == 3)
        #expect(nextKeys.isDisjoint(with: Set(first)))
    }

    @Test func servesSomethingEvenWhenEverythingWasSeen() {
        let scheduler = makeScheduler()
        let pool = levelOnePool
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        scheduler.markServed(pool.map(\.romaji), at: start)

        let next = scheduler.prioritized(pool, count: 3, level: 1, now: start.addingTimeInterval(60))
        #expect(next.count == 3)
        #expect(Set(next.map(\.romaji)).count == 3)
    }

    @Test func oldServedKeysFallOutOfTheWindow() {
        let scheduler = makeScheduler()
        let pool = levelOnePool
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        scheduler.markServed(Array(pool.prefix(3)).map(\.romaji), at: start)

        let recent = scheduler.recentKeys(now: start.addingTimeInterval(60))
        #expect(recent.count == 3)
        let old = scheduler.recentKeys(now: start.addingTimeInterval(15 * 86_400))
        #expect(old.isEmpty)
    }

    @Test func promotesAnExpressionOfTheRequestedLevel() {
        let scheduler = makeScheduler()
        let pool = BancoStore.all.filter { !$0.isSoundEffect }
        let next = scheduler.prioritized(pool, count: 3, level: 2, now: Date(timeIntervalSince1970: 1_800_000_000))
        #expect(next.first?.livello == 2)
    }
}

@Suite("Quiz level")
@MainActor
struct QuizLevelTests {
    private func answers(correct: Int, distinct: Int, total: Int = 12) -> [QuizAnswer] {
        (0..<total).map { index in
            QuizAnswer(
                chiave: "key-\(index % distinct)",
                formato: .meaning,
                livello: 1,
                corretta: index < correct,
                orecchioPuro: true
            )
        }
    }

    @Test func needsTwelveAnswersBeforeMoving() {
        let original = QuizLevel.current
        defer { QuizLevel.current = original }
        QuizLevel.current = 1
        #expect(QuizLevel.recompute(from: answers(correct: 5, distinct: 5, total: 5)) == 1)
    }

    @Test func risesWithEightyPercentAndEightDistinct() {
        let original = QuizLevel.current
        defer { QuizLevel.current = original }
        QuizLevel.current = 1
        #expect(QuizLevel.recompute(from: answers(correct: 10, distinct: 8)) == 2)
    }

    @Test func neverGoesDown() {
        let original = QuizLevel.current
        defer { QuizLevel.current = original }
        QuizLevel.current = 3
        #expect(QuizLevel.recompute(from: answers(correct: 2, distinct: 8)) == 3)
    }
}
