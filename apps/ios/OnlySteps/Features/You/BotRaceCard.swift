import SwiftUI

/// Today against one of the bots, at the same time of day.
struct BotRaceCard: View {
    /// Nil while the steps are loading.
    let race: BotRace?
    @Binding var bot: Bot

    private static let todayColor = OSColor.chart1
    private static let botColor = OSColor.chart3

    var body: some View {
        OSCard {
            VStack(alignment: .leading, spacing: OSSpace._4) {
                Text("Race a bot").font(.headline)

                VStack(alignment: .leading, spacing: OSSpace._2) {
                    Picker("Race against", selection: $bot) {
                        ForEach(Bot.allCases) { option in
                            Text(option.name).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text(bot.tagline)
                        .font(.footnote)
                        .foregroundStyle(OSColor.mutedForeground)
                        .fixedSize(horizontal: false, vertical: true)
                }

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
                    RaceLane(
                        title: "You",
                        steps: race?.today,
                        solid: fraction(race?.today),
                        color: Self.todayColor
                    )
                    RaceLane(
                        title: "\(bot.name) by now",
                        steps: race?.botSoFar,
                        solid: fraction(race?.botSoFar),
                        ghost: fraction(race?.botTotal),
                        color: Self.botColor
                    )
                }

                if race?.usual.isGuess == true {
                    Text("The bots are guessing at your pace for now. After a few days of steps they tune themselves to you.")
                        .font(.footnote)
                        .foregroundStyle(OSColor.mutedForeground)
                }
            }
        }
    }

    // MARK: - Words

    private var headline: String {
        guard let race else { return "Lining up…" }
        switch race.standing {
        case .won(let by): return "You beat \(bot.name) by \(by.formatted())"
        case .ahead(let by): return "\(by.formatted()) ahead of \(bot.name)"
        case .level: return race.botSoFar == 0 ? "\(bot.name) isn't moving yet" : "Neck and neck with \(bot.name)"
        case .behind(let by): return "\(by.formatted()) to catch \(bot.name)"
        }
    }

    private var detail: String {
        guard let race else { return " " }
        switch race.standing {
        case .won:
            return "\(bot.name) tops out at \(race.botTotal.formatted()) today. Everything from here is a bonus."
        case .ahead, .level, .behind:
            return "\(bot.name) is heading for \(race.botTotal.formatted()) today. \(race.stepsToWin.formatted()) more wins the day."
        }
    }

    private var symbol: String {
        guard let race else { return "flag.checkered" }
        switch race.standing {
        case .won: return "trophy.fill"
        case .ahead: return "hare.fill"
        case .level: return race.botSoFar == 0 ? "moon.zzz.fill" : "equal.circle.fill"
        case .behind: return "figure.walk"
        }
    }

    private var symbolColor: Color {
        guard let race else { return OSColor.mutedForeground }
        switch race.standing {
        case .won: return OSColor.podiumGold
        case .ahead: return OSColor.success
        case .level: return race.botSoFar == 0 ? OSColor.mutedForeground : OSColor.success
        case .behind: return Self.botColor
        }
    }

    /// Both lanes share one scale: the larger of today and the bot's total.
    private func fraction(_ steps: Int?) -> Double {
        guard let race, let steps else { return 0 }
        let scale = max(race.today, race.botTotal, 1)
        return min(1, Double(steps) / Double(scale))
    }
}

#Preview("Race a bot") {
    let usual = UsualSteps(steps: 8_000, isGuess: false)
    ScrollView {
        VStack(spacing: OSSpace._4) {
            BotRaceCard(
                race: BotRace(bot: .tempo, today: 5_240, botSoFar: 4_100, botTotal: 8_120, usual: usual),
                bot: .constant(.tempo)
            )
            BotRaceCard(
                race: BotRace(bot: .blitz, today: 3_100, botSoFar: 5_960, botTotal: 9_840, usual: usual),
                bot: .constant(.blitz)
            )
            BotRaceCard(
                race: BotRace(bot: .dawdle, today: 7_016, botSoFar: 5_200, botTotal: 6_390, usual: usual),
                bot: .constant(.dawdle)
            )
            BotRaceCard(
                race: BotRace(bot: .dawdle, today: 0, botSoFar: 0, botTotal: 4_650, usual: UsualSteps(steps: 6_000, isGuess: true)),
                bot: .constant(.dawdle)
            )
            BotRaceCard(race: nil, bot: .constant(.tempo))
        }
        .padding(OSSpace._4)
    }
    .background(OSColor.background)
}
