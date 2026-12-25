import Foundation
import Testing
@testable import OnlySteps

struct SelfRaceTests {
    let newYork = StepCalendar(timeZone: TimeZone(identifier: "America/New_York")!)

    private func date(_ iso: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: iso))
    }

    private func race(today: Int, soFar: Int, total: Int) -> SelfRace {
        SelfRace(baseline: .lastWeek, baselineDay: .distantPast, today: today, baselineSoFar: soFar, baselineTotal: total)
    }

    @Test func lastWeekIsTheDefaultOrderAndSevenDaysBack() {
        #expect(SelfRaceBaseline.allCases.first == .lastWeek)
        #expect(SelfRaceBaseline.lastWeek.daysBack == 7)
        #expect(SelfRaceBaseline.yesterday.daysBack == 1)
    }

    @Test func lastWeekWindowIsTheSameWeekdayAtTheSameTime() throws {
        // Wednesday October 14, 2026 at 12:00 in New York.
        let now = try date("2026-10-14T16:00:00Z")
        let window = newYork.selfRaceWindow(for: .lastWeek, now: now)

        #expect(newYork.dayKey(for: window.todayStart) == "2026-10-14")
        #expect(newYork.dayKey(for: window.baselineStart) == "2026-10-07")
        #expect(try window.baselineNow == date("2026-10-07T16:00:00Z"))
        #expect(try window.baselineEnd == date("2026-10-08T04:00:00Z"))
    }

    @Test func yesterdayWindowIsOneDayBack() throws {
        let now = try date("2026-10-14T16:00:00Z")
        let window = newYork.selfRaceWindow(for: .yesterday, now: now)

        #expect(newYork.dayKey(for: window.baselineStart) == "2026-10-13")
        #expect(try window.baselineNow == date("2026-10-13T16:00:00Z"))
    }

    @Test func windowKeepsTheWallClockTimeAcrossDaylightSaving() throws {
        // Clocks went forward on March 8, 2026. 15:00 EDT on March 10 is
        // 19:00 UTC; 15:00 EST on March 3 is 20:00 UTC.
        let now = try date("2026-03-10T19:00:00Z")
        let window = newYork.selfRaceWindow(for: .lastWeek, now: now)

        #expect(newYork.dayKey(for: window.baselineStart) == "2026-03-03")
        #expect(try window.baselineNow == date("2026-03-03T20:00:00Z"))
        #expect(try window.baselineStart == date("2026-03-03T05:00:00Z"))
        #expect(try window.baselineEnd == date("2026-03-04T05:00:00Z"))
    }

    @Test func standings() {
        #expect(race(today: 500, soFar: 0, total: 0).standing == .noBaseline)
        #expect(race(today: 9_500, soFar: 4_000, total: 9_000).standing == .won(by: 500))
        #expect(race(today: 5_000, soFar: 4_000, total: 9_000).standing == .ahead(by: 1_000))
        #expect(race(today: 4_000, soFar: 4_000, total: 9_000).standing == .level)
        #expect(race(today: 3_000, soFar: 4_000, total: 9_000).standing == .behind(by: 1_000))
        // Matching the full total is not a win yet.
        #expect(race(today: 9_000, soFar: 9_000, total: 9_000).standing == .level)
    }

    @Test func stepsToWin() {
        #expect(race(today: 3_000, soFar: 4_000, total: 9_000).stepsToWin == 6_001)
        #expect(race(today: 9_000, soFar: 9_000, total: 9_000).stepsToWin == 1)
        #expect(race(today: 9_500, soFar: 4_000, total: 9_000).stepsToWin == 0)
        #expect(race(today: 500, soFar: 0, total: 0).stepsToWin == 0)
    }
}
