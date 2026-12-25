import SwiftUI

/// Today against an earlier day of your own, at the same time of day.
struct SelfRaceCard: View {
    /// Nil while the steps are loading.
    let race: SelfRace?
    @Binding var baseline: SelfRaceBaseline
    var now: Date = .now

    private static let todayColor = OSColor.chart1
    private static let baselineColor = OSColor.chart2

    var body: some View {
        OSCard {
            VStack(alignment: .leading, spacing: OSSpace._4) {
                Text("Race yourself").font(.headline)

                Picker("Race against", selection: $baseline) {
                    ForEach(SelfRaceBaseline.allCases) { option in
                        Text(Self.name(of: option, now: now).capitalizedFirst).tag(option)
                    }
                }
                .pickerStyle(.segmented)

                HStack(alignment: .top, spacing: OSSpace._3) {
                    Image(systemName: symbol)
                        .font(.title2)
                        .foregroundStyle(symbolColor)
                        .frame(width: OSSpace._8)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: OSSpace._1) {
                        Text(headline).font(.title3.bold())
                        Text(detail).font(.footnote).foregroundStyle(OSColor.mutedForeground)
                    }
                }
                .accessibilityElement(children: .combine)

                VStack(alignment: .leading, spacing: OSSpace._3) {
                    lane(
                        title: "Today",
                        steps: race?.today,
                        solid: fraction(race?.today),
                        ghost: 0,
                        color: Self.todayColor
                    )
                    lane(
                        title: "\(baselineName.capitalizedFirst) by now",
                        steps: race?.baselineSoFar,
                        solid: fraction(race?.baselineSoFar),
                        ghost: fraction(race?.baselineTotal),
                        color: Self.baselineColor
                    )
                }
            }
        }
    }

    // MARK: - Words

    /// "last Tuesday" or "yesterday".
    static func name(of baseline: SelfRaceBaseline, now: Date) -> String {
        switch baseline {
        case .yesterday:
            return "yesterday"
        case .lastWeek:
            // One week back is the same weekday as today.
            return "last \(now.formatted(.dateTime.weekday(.wide)))"
        }
    }

    private var baselineName: String { Self.name(of: baseline, now: now) }

    private var headline: String {
        guard let race else { return "Lining up…" }
        switch race.standing {
        case .noBaseline: return "Today sets the bar"
        case .won(let by): return "You beat \(baselineName) by \(by.formatted())"
        case .ahead(let by): return "\(by.formatted()) ahead of \(baselineName)"
        case .level: return "Neck and neck with \(baselineName)"
        case .behind(let by): return "\(by.formatted()) to catch \(baselineName)"
        }
    }

    private var detail: String {
        guard let race else { return " " }
        switch race.standing {
        case .noBaseline:
            return "No steps from \(baselineName) to race, so today is the one to beat next time."
        case .won:
            return "\(baselineName.capitalizedFirst) finished with \(race.baselineTotal.formatted()). Everything from here is a bonus."
        case .ahead, .level, .behind:
            return "\(baselineName.capitalizedFirst) finished with \(race.baselineTotal.formatted()). \(race.stepsToWin.formatted()) more today wins the day."
        }
    }

    private var symbol: String {
        guard let race else { return "flag.checkered" }
        switch race.standing {
        case .won: return "trophy.fill"
        case .ahead: return "hare.fill"
        case .level: return "equal.circle.fill"
        case .behind: return "figure.walk"
        case .noBaseline: return "flag.fill"
        }
    }

    private var symbolColor: Color {
        guard let race else { return OSColor.mutedForeground }
        switch race.standing {
        case .won: return OSColor.podiumGold
        case .ahead, .level: return OSColor.success
        case .behind: return Self.baselineColor
        case .noBaseline: return OSColor.mutedForeground
        }
    }

    // MARK: - Lanes

    /// Both lanes share one scale: the larger of today and the earlier day's total.
    private func fraction(_ steps: Int?) -> Double {
        guard let race, let steps else { return 0 }
        let scale = max(race.today, race.baselineTotal, 1)
        return min(1, Double(steps) / Double(scale))
    }

    /// A labelled bar. `ghost` is drawn faintly behind `solid`; it shows where
    /// the earlier day ended up.
    private func lane(title: String, steps: Int?, solid: Double, ghost: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: OSSpace._1) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.subheadline).foregroundStyle(OSColor.mutedForeground)
                Spacer()
                if let steps {
                    StepCountText(steps: steps, font: .subheadline.bold())
                } else {
                    Text("–").font(.subheadline.bold())
                }
            }
            GeometryReader { proxy in
                let height = proxy.size.height
                ZStack(alignment: .leading) {
                    Capsule().fill(OSColor.muted)
                    if ghost > 0 {
                        Capsule().fill(color.opacity(0.3))
                            .frame(width: max(height, proxy.size.width * ghost))
                    }
                    if solid > 0 {
                        Capsule().fill(color)
                            .frame(width: max(height, proxy.size.width * solid))
                    }
                }
            }
            .frame(height: OSSpace._3)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

private extension String {
    /// Uppercases only the first letter, so "last Tuesday" keeps its weekday.
    var capitalizedFirst: String {
        prefix(1).uppercased() + dropFirst()
    }
}

#Preview("Race yourself") {
    ScrollView {
        VStack(spacing: OSSpace._4) {
            SelfRaceCard(
                race: SelfRace(baseline: .lastWeek, baselineDay: .now, today: 5_240, baselineSoFar: 4_000, baselineTotal: 9_412),
                baseline: .constant(.lastWeek)
            )
            SelfRaceCard(
                race: SelfRace(baseline: .yesterday, baselineDay: .now, today: 3_100, baselineSoFar: 3_960, baselineTotal: 7_800),
                baseline: .constant(.yesterday)
            )
            SelfRaceCard(
                race: SelfRace(baseline: .lastWeek, baselineDay: .now, today: 10_616, baselineSoFar: 8_200, baselineTotal: 9_412),
                baseline: .constant(.lastWeek)
            )
            SelfRaceCard(
                race: SelfRace(baseline: .yesterday, baselineDay: .now, today: 640, baselineSoFar: 0, baselineTotal: 0),
                baseline: .constant(.yesterday)
            )
            SelfRaceCard(race: nil, baseline: .constant(.lastWeek))
        }
        .padding(OSSpace._4)
    }
    .background(OSColor.background)
}
