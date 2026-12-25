import Foundation

/// A made-up rival to race for a day. Its pace is set from the person's own
/// usual steps, so the same bot is a fair match for a 4,000-a-day walker and
/// a 14,000-a-day one. Everything is worked out on the phone; only the person
/// sees their bots.
enum Bot: String, CaseIterable, Identifiable, Sendable {
    /// Easygoing: starts late and aims under your usual day.
    case dawdle
    /// Steady: an even pace that lands on your usual day.
    case tempo
    /// Tough: up early and aims above your usual day.
    case blitz

    var id: String { rawValue }

    var name: String {
        switch self {
        case .dawdle: "Dawdle"
        case .tempo: "Tempo"
        case .blitz: "Blitz"
        }
    }

    /// One line of character, shown under the picker.
    var tagline: String {
        switch self {
        case .dawdle: "Sleeps in, takes the scenic route, and aims a bit under your usual day."
        case .tempo: "Same pace from breakfast to bedtime, and lands on your usual day."
        case .blitz: "Up before sunrise and aims well above your usual day."
        }
    }

    /// The share of the person's usual day the bot aims for.
    var effort: Double {
        switch self {
        case .dawdle: 0.8
        case .tempo: 1.0
        case .blitz: 1.2
        }
    }

    /// How far one day's aim can swing either way, as a share of it. Keeps
    /// the bot from posting the same number every day.
    var swing: Double {
        switch self {
        case .dawdle: 0.12
        case .tempo: 0.04
        case .blitz: 0.08
        }
    }

    /// Hour of the day (0-24) the bot takes its first step.
    var wakeHour: Double {
        switch self {
        case .dawdle: 9
        case .tempo: 7
        case .blitz: 5.5
        }
    }

    /// Hour of the day the bot stops, with its full total on the board. Early
    /// enough that an evening walk can still win the day.
    var restHour: Double {
        switch self {
        case .dawdle: 21
        case .tempo: 21
        case .blitz: 20
        }
    }

    /// Shapes the day between waking and resting: 1 is an even pace, above 1
    /// saves steps for later, below 1 gets them in early.
    var curve: Double {
        switch self {
        case .dawdle: 1.3
        case .tempo: 1.0
        case .blitz: 0.8
        }
    }

    /// The bot's full total for the day `dayKey` (`yyyy-MM-dd`). The same
    /// inputs always give the same total, so it holds still all day.
    func total(usual: Int, dayKey: String) -> Int {
        let wobble = (Self.unit(seed: "\(rawValue)|\(dayKey)") * 2 - 1) * swing
        let total = Double(max(usual, 0)) * effort * (1 + wobble)
        return max(1, Int(total.rounded()))
    }

    /// The share of its total the bot has by `hour` (0-24): 0 before it
    /// wakes, 1 once it rests.
    func share(atHour hour: Double) -> Double {
        let progress = (hour - wakeHour) / (restHour - wakeHour)
        return pow(min(1, max(0, progress)), curve)
    }

    /// A stable number in 0..<1 for `seed` (FNV-1a, then a mixing step). `Hasher` is no use here:
    /// it is seeded differently on every launch.
    static func unit(seed: String) -> Double {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in seed.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        // FNV leaves its top bits almost unchanged when only the last
        // character differs, as it does from one day to the next, so stir.
        hash ^= hash >> 33
        hash = hash &* 0xff51_afd7_ed55_8ccd
        hash ^= hash >> 33
        hash = hash &* 0xc4ce_b9fe_1a85_ec53
        hash ^= hash >> 33
        return Double(hash >> 11) / Double(UInt64(1) << 53)
    }
}

/// What a normal day looks like for the person, which sets every bot's pace.
struct UsualSteps: Sendable, Equatable {
    /// How many finished days are looked at.
    static let windowDays = 14
    /// Fewer days with steps than this and the usual is a guess.
    static let minimumDays = 3
    /// The guess used until enough days are in.
    static let startingGuess = 6_000
    /// A floor, so a quiet fortnight doesn't make the bots trivial.
    static let floor = 2_000

    let steps: Int
    /// True when there were too few days to go on and `steps` is the guess.
    let isGuess: Bool
}

extension UsualSteps {
    /// The median of the days that have steps. A median, so one long hike or
    /// one day with the phone left at home doesn't move the bots.
    init(recentDays: [Int]) {
        let days = recentDays.filter { $0 > 0 }.sorted()
        guard days.count >= Self.minimumDays else {
            self.init(steps: Self.startingGuess, isGuess: true)
            return
        }
        let middle = days.count / 2
        let median = days.count.isMultiple(of: 2) ? (days[middle - 1] + days[middle]) / 2 : days[middle]
        self.init(steps: max(median, Self.floor), isGuess: false)
    }
}

/// Today's steps against a bot.
struct BotRace: Sendable, Equatable {
    enum Standing: Sendable, Equatable {
        /// Today already passed the bot's full total.
        case won(by: Int)
        /// More steps than the bot has by this time.
        case ahead(by: Int)
        case level
        /// Fewer steps than the bot has by this time.
        case behind(by: Int)
    }

    let bot: Bot
    /// Steps so far today.
    let today: Int
    /// Steps the bot has by this time of day.
    let botSoFar: Int
    /// Steps the bot finishes the day with.
    let botTotal: Int
    let usual: UsualSteps

    var standing: Standing {
        if today > botTotal { return .won(by: today - botTotal) }
        if today > botSoFar { return .ahead(by: today - botSoFar) }
        if today == botSoFar { return .level }
        return .behind(by: botSoFar - today)
    }

    /// Steps still needed to pass the bot's total; zero once won.
    var stepsToWin: Int {
        max(0, botTotal - today + 1)
    }
}

extension BotRace {
    /// The race as it stands at `now`.
    init(bot: Bot, today: Int, usual: UsualSteps, calendar: StepCalendar, now: Date) {
        let total = bot.total(usual: usual.steps, dayKey: calendar.dayKey(for: now))
        let soFar = Int((Double(total) * bot.share(atHour: calendar.hourOfDay(at: now))).rounded(.down))
        self.init(bot: bot, today: today, botSoFar: min(soFar, total), botTotal: total, usual: usual)
    }
}

extension StepCalendar {
    /// The wall-clock time of `date` as hours since midnight, such as 13.5
    /// for half past one.
    func hourOfDay(at date: Date) -> Double {
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        return Double(parts.hour ?? 0) + Double(parts.minute ?? 0) / 60 + Double(parts.second ?? 0) / 3_600
    }
}
