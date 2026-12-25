import SwiftUI

struct YouView: View {
    @Environment(AppModel.self) private var app
    @State private var today: Int?
    @State private var week: Int?
    @State private var errorMessage: String?
    @State private var race: SelfRace?
    @State private var confettiRun = 0
    /// Which earlier day to race. Kept on this device.
    @AppStorage("selfRaceBaseline") private var baseline: SelfRaceBaseline = .lastWeek
    /// The day and baseline last celebrated, so a win throws confetti once.
    @AppStorage("selfRaceCelebrated") private var celebrated = ""
    @State private var botRace: BotRace?
    /// Which bot to race. Kept on this device.
    @AppStorage("botRaceBot") private var bot: Bot = .tempo
    /// The day and bot last celebrated, so a win throws confetti once.
    @AppStorage("botRaceCelebrated") private var botCelebrated = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: OSSpace._4) {
                    HStack(spacing: OSSpace._3) {
                        AvatarView(name: app.profile?.displayName ?? "", imageURL: app.profile?.avatarURL, size: OSSpace._12)
                        VStack(alignment: .leading) {
                            Text(app.profile?.displayName ?? " ").font(.title3.bold())
                            Text(app.profile?.timeZone ?? TimeZone.current.identifier)
                                .font(.footnote)
                                .foregroundStyle(OSColor.mutedForeground)
                        }
                    }

                    HStack(spacing: OSSpace._3) {
                        stat("Today", today)
                        stat("This week", week)
                    }

                    SelfRaceCard(race: race, baseline: $baseline)

                    BotRaceCard(race: botRace, bot: $bot)

                    if let errorMessage {
                        Text(errorMessage).font(.footnote).foregroundStyle(OSColor.destructive)
                    }

                    Text("Steps come from Apple Health. To change access, open Settings › Health › Data Access & Devices › \(AppConfig.displayName).")
                        .font(.footnote)
                        .foregroundStyle(OSColor.mutedForeground)

                    Button("Sign out", role: .destructive) {
                        Task { await app.signOut() }
                    }
                    .buttonStyle(.osDestructive)
                    .padding(.top, OSSpace._6)
                }
                .padding(OSSpace._4)
            }
            .background(OSColor.background)
            .navigationTitle("You")
            .refreshable { await load() }
            .task { await load() }
            .onChange(of: baseline) {
                race = nil
                Task { await loadRace() }
            }
            .onChange(of: bot) {
                botRace = nil
                Task { await loadBotRace() }
            }
            .overlay { ConfettiView(run: confettiRun) }
        }
    }

    private func stat(_ title: String, _ steps: Int?) -> some View {
        OSCard {
            VStack(alignment: .leading, spacing: OSSpace._1) {
                Text(title).font(.subheadline).foregroundStyle(OSColor.mutedForeground)
                if let steps {
                    StepCountText(steps: steps, font: .title.bold())
                } else {
                    Text("–").font(.title.bold())
                }
            }
        }
    }

    private func load() async {
        do {
            let summary = try await StepSync.shared.localSummary()
            withAnimation {
                today = summary.today
                week = summary.week
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        await loadRace()
        await loadBotRace()
        await StepSync.shared.syncRecentDays()
    }

    private func loadRace() async {
        let wanted = baseline
        guard let loaded = try? await StepSync.shared.selfRace(against: wanted) else { return }
        // The picker may have moved on while Health was being read.
        guard wanted == baseline else { return }
        withAnimation { race = loaded }
        celebrateIfWon(loaded)
    }

    private func celebrateIfWon(_ race: SelfRace) {
        guard case .won = race.standing else { return }
        let key = "\(StepCalendar().dayKey(for: .now))|\(race.baseline.rawValue)"
        guard celebrated != key else { return }
        celebrated = key
        if !reduceMotion { confettiRun += 1 }
    }

    private func loadBotRace() async {
        let wanted = bot
        guard let loaded = try? await StepSync.shared.botRace(against: wanted) else { return }
        // The picker may have moved on while Health was being read.
        guard wanted == bot else { return }
        withAnimation { botRace = loaded }
        celebrateIfWon(loaded)
    }

    private func celebrateIfWon(_ race: BotRace) {
        guard case .won = race.standing else { return }
        let key = "\(StepCalendar().dayKey(for: .now))|\(race.bot.rawValue)"
        guard botCelebrated != key else { return }
        botCelebrated = key
        if !reduceMotion { confettiRun += 1 }
    }
}
