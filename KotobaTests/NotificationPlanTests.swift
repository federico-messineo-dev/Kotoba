import Foundation
import Testing
@testable import Kotoba

struct NotificationPlanTests {
    private func calendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Rome") ?? .current
        return calendar
    }

    private func now(_ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 9, minute: 0)) ?? .now
    }

    @Test
    func planOftenUsesThreePerDayAtLeastThreeHoursApart() {
        let calendar = calendar()
        let start = now(calendar)
        var hours = [10, 14, 18]
        var index = 0
        let plan = NotificationPlanner.plan(
            now: start,
            quiz: .often,
            phrase: .often,
            calendar: calendar,
            randomHour: { _ in
                let hour = hours[index % hours.count]
                index += 1
                return hour
            }
        )

        #expect(plan.count == 21)
        #expect(plan.filter { $0.kind == .quiz }.count == 14)
        let contentKinds: Set<NotificationKind> = [.phrase, .story, .word, .review]
        #expect(plan.filter { contentKinds.contains($0.kind) }.count == 7)

        let byDay = Dictionary(grouping: plan) { calendar.startOfDay(for: $0.date) }
        for day in byDay.values {
            #expect(day.count <= NotificationPlanner.maximumPerDay)
            let sorted = day.map(\.date).sorted()
            for (first, second) in zip(sorted, sorted.dropFirst()) {
                #expect(second.timeIntervalSince(first) >= NotificationPlanner.minimumSpacing)
            }
        }
    }

    @Test
    func planNeverIsEmpty() {
        let calendar = calendar()
        let plan = NotificationPlanner.plan(
            now: now(calendar),
            quiz: .never,
            phrase: .never,
            calendar: calendar
        )
        #expect(plan.isEmpty)
    }

    @Test
    func planRareUsesAllFiveNotificationsInsideSevenDays() {
        let calendar = calendar()
        let start = now(calendar)
        let end = calendar.date(byAdding: .day, value: 7, to: calendar.startOfDay(for: start)) ?? start
        let plan = NotificationPlanner.plan(
            now: start,
            quiz: .rare,
            phrase: .rare,
            calendar: calendar
        )

        #expect(plan.count == 5)
        #expect(plan.allSatisfy { $0.date >= start && $0.date < end })
        #expect(plan.allSatisfy { calendar.component(.hour, from: $0.date) >= 10 })
        #expect(plan.allSatisfy { calendar.component(.hour, from: $0.date) <= 21 })
    }

    @Test
    func planUsesQuizAndTodayRoutes() {
        let calendar = calendar()
        let plan = NotificationPlanner.plan(
            now: now(calendar),
            quiz: .normal,
            phrase: .normal,
            calendar: calendar
        )
        #expect(plan.contains { $0.kind == .quiz && $0.route == "quiz" })
        #expect(plan.contains { $0.kind == .phrase && $0.route == "today" })
    }

    @Test
    func planRotatesAllFiveNotificationKinds() {
        let calendar = calendar()
        let plan = NotificationPlanner.plan(
            now: now(calendar),
            quiz: .normal,
            phrase: .often,
            calendar: calendar
        )
        #expect(Set(plan.map(\.kind)) == Set(NotificationKind.allCases))
    }
}
