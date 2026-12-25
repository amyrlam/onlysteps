import Foundation
import Testing
@testable import OnlySteps

struct BotRaceTests {
    let newYork = StepCalendar(timeZone: TimeZone(identifier: "America/New_York")!)
    let usual = UsualSteps(steps: 10_000, isGuess: false)

    private func date(_ iso: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: iso))
    }

    private func race(today: Int, soFar: Int, total: Int) -> BotRace {
        BotRace(bot: .tempo, today: today, botSoFar: soFar, botTotal: total, usual: usual)
    }

    // MARK: - Bots

    @Test func threeBotsWithNamesOfTheirOwn() {
        #expect(Bot.allCases.map(\.name) == ["Dawdle", "Tempo", "Blitz"])
        #expect(Bot.allCases.allSatisfy { !$0.name.localizedCaseInsensitiveContains("chill") })
    }

    @Test func totalsStayWithinEachBotsRange() {
        for bot in Bot.allCases {
            for day in 1...28 {
                let key = "2026-02-" + (day < 10 ? "0\(day)" : "\(day)")
                let total = Double(bot.total(usual: 10_000, dayKey: key))
                #expect(total >= 10_000 * bot.effort * (1 - bot.swing) - 1)
                #expect(total <= 10_000 * bot.effort * (1 + bot.swing) + 1)
            }
        }
    }

    @Test func easierBotsAlwaysFinishLower() {
        for day in 10...28 {
            let key = "2026-02-\(day)"
            let totals = Bot.allCases.map { $0.total(usual: 7_300, dayKey: key) }
            #expect(totals[0] < totals[1])
            #expect(totals[1] < totals[2])
        }
    }

    @Test func totalsHoldStillWithinADayAndChangeBetweenDays() {
        #expect(Bot.dawdle.total(usual: 10_000, dayKey: "2026-10-14") == 8_202)
        #expect(Bot.dawdle.total(usual: 10_000, dayKey: "2026-10-14") == 8_202)
        #expect(Bot.dawdle.total(usual: 10_000, dayKey: "2026-10-15") == 8_781)
        #expect(Bot.tempo.total(usual: 10_000, dayKey: "2026-10-14") == 10_353)
        #expect(Bot.blitz.total(usual: 10_000, dayKey: "2026-10-14") == 12_558)
    }

    @Test func totalsScaleWithThePerson() {
        let light = Bot.tempo.total(usual: 4_000, dayKey: "2026-10-14")
        let heavy = Bot.tempo.total(usual: 14_000, dayKey: "2026-10-14")
        #expect(abs(Double(heavy) / Double(light) - 3.5) < 0.01)
        #expect(Bot.tempo.total(usual: 0, dayKey: "2026-10-14") == 1)
    }

    @Test func shareRunsFromWakingToResting() {
        for bot in Bot.allCases {
            #expect(bot.share(atHour: 0) == 0)
            #expect(bot.share(atHour: bot.wakeHour) == 0)
            #expect(bot.share(atHour: bot.restHour) == 1)
            #expect(bot.share(atHour: 23.9) == 1)
            var last = 0.0
            for quarter in 0...96 {
                let share = bot.share(atHour: Double(quarter) / 4)
                #expect(share >= last)
                last = share
            }
        }
        #expect(Bot.tempo.share(atHour: 14) == 0.5)
    }

    @Test func toughBotIsAheadOfTheOthersAllDay() {
        for hour in stride(from: 6.0, through: 19.5, by: 0.5) {
            #expect(Bot.blitz.share(atHour: hour) > Bot.tempo.share(atHour: hour))
        }
        for hour in stride(from: 7.5, through: 20.5, by: 0.5) {
            #expect(Bot.tempo.share(atHour: hour) > Bot.dawdle.share(atHour: hour))
        }
    }

    // MARK: - Usual day

    @Test func usualIsTheMedianOfDaysWithSteps() {
        #expect(UsualSteps(recentDays: [4_000, 0, 9_000, 6_000, 0]) == UsualSteps(steps: 6_000, isGuess: false))
        #expect(UsualSteps(recentDays: [4_000, 5_000, 7_000, 30_000]) == UsualSteps(steps: 6_000, isGuess: false))
    }

    @Test func usualIsAGuessUntilThreeDaysAreIn() {
        #expect(UsualSteps(recentDays: []) == UsualSteps(steps: 6_000, isGuess: true))
        #expect(UsualSteps(recentDays: [0, 12_000, 0, 9_000]) == UsualSteps(steps: 6_000, isGuess: true))
    }

    @Test func usualHasAFloor() {
        #expect(UsualSteps(recentDays: [300, 500, 800]) == UsualSteps(steps: 2_000, isGuess: false))
    }

    // MARK: - Race

    @Test func hourOfDayIsWallClockTime() throws {
        // 13:30 in New York, in summer time and in winter time.
        #expect(try newYork.hourOfDay(at: date("2026-10-14T17:30:00Z")) == 13.5)
        #expect(try newYork.hourOfDay(at: date("2026-12-14T18:30:00Z")) == 13.5)
    }

    @Test func raceUsesTheBotsPaceAtThisTimeOfDay() throws {
        // Wednesday October 14, 2026 at 14:00 in New York: Tempo is halfway.
        let afternoon = try BotRace(bot: .tempo, today: 6_000, usual: usual, calendar: newYork, now: date("2026-10-14T18:00:00Z"))
        #expect(afternoon.botTotal == 10_353)
        #expect(afternoon.botSoFar == 5_176)
        #expect(afternoon.standing == .ahead(by: 824))

        let early = try BotRace(bot: .tempo, today: 0, usual: usual, calendar: newYork, now: date("2026-10-14T10:00:00Z"))
        #expect(early.botSoFar == 0)
        #expect(early.standing == .level)

        let night = try BotRace(bot: .tempo, today: 9_000, usual: usual, calendar: newYork, now: date("2026-10-15T03:00:00Z"))
        #expect(night.botSoFar == 10_353)
        #expect(night.standing == .behind(by: 1_353))
    }

    @Test func standings() {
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
    }
}
