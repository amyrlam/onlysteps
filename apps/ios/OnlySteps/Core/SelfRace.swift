import Foundation

/// Which earlier day today is raced against.
enum SelfRaceBaseline: String, CaseIterable, Identifiable, Sendable {
    /// The same weekday one week ago. The default, because weekdays and
    /// weekends tend to look different.
    case lastWeek
    case yesterday

    var id: String { rawValue }

    var daysBack: Int {
        switch self {
        case .lastWeek: 7
        case .yesterday: 1
        }
    }
}

/// The moments that bound a race between today and an earlier day.
struct SelfRaceWindow: Sendable, Equatable {
    /// Local midnight that started today.
    let todayStart: Date
    /// Local midnight that started the earlier day.
    let baselineStart: Date
    /// The same time of day as now, on the earlier day.
    let baselineNow: Date
    /// Local midnight that ended the earlier day.
    let baselineEnd: Date
}

/// Today's steps against an earlier day of your own.
struct SelfRace: Sendable, Equatable {
    enum Standing: Sendable, Equatable {
        /// The earlier day has no steps, so there is nothing to race.
        case noBaseline
        /// Today already passed the earlier day's full total.
        case won(by: Int)
        /// More steps than the earlier day had by this time.
        case ahead(by: Int)
        case level
        /// Fewer steps than the earlier day had by this time.
        case behind(by: Int)
    }

    let baseline: SelfRaceBaseline
    /// Local midnight that started the earlier day.
    let baselineDay: Date
    /// Steps so far today.
    let today: Int
    /// Steps the earlier day had by this time of day.
    let baselineSoFar: Int
    /// Steps the earlier day finished with.
    let baselineTotal: Int

    var standing: Standing {
        if baselineTotal <= 0 { return .noBaseline }
        if today > baselineTotal { return .won(by: today - baselineTotal) }
        if today > baselineSoFar { return .ahead(by: today - baselineSoFar) }
        if today == baselineSoFar { return .level }
        return .behind(by: baselineSoFar - today)
    }

    /// Steps still needed to pass the earlier day's total; zero once won.
    var stepsToWin: Int {
        guard baselineTotal > 0 else { return 0 }
        return max(0, baselineTotal - today + 1)
    }
}

extension StepCalendar {
    /// The earlier day to race for `baseline`, and the moment on it that
    /// matches the current time of day.
    func selfRaceWindow(for baseline: SelfRaceBaseline, now: Date) -> SelfRaceWindow {
        let todayStart = calendar.startOfDay(for: now)
        let back = -baseline.daysBack
        let baselineStart = calendar.startOfDay(
            for: calendar.date(byAdding: .day, value: back, to: todayStart) ?? todayStart
        )
        let baselineEnd = calendar.date(byAdding: .day, value: 1, to: baselineStart) ?? baselineStart
        // Adding whole days keeps the wall-clock time, also across a DST change.
        let sameTime = calendar.date(byAdding: .day, value: back, to: now) ?? baselineStart
        let baselineNow = min(max(sameTime, baselineStart), baselineEnd)
        return SelfRaceWindow(
            todayStart: todayStart,
            baselineStart: baselineStart,
            baselineNow: baselineNow,
            baselineEnd: baselineEnd
        )
    }
}
