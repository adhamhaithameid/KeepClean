import SwiftUI

struct StatsTabView: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        let progress = settings.progress
        let unlocked = Set(progress.unlocked())

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                KeepCleanPanel {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Level \(progress.level)")
                            .font(KeepCleanType.display)
                        Spacer()
                        Label(
                            "\(progress.currentStreak()) day streak", systemImage: "flame.fill"
                        )
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(KeepCleanPalette.orange)
                    }
                    ProgressView(value: progress.levelFraction)
                        .tint(KeepCleanPalette.teal)
                    Text("\(progress.pointsToNextLevel) points to level \(progress.level + 1)")
                        .font(KeepCleanType.caption)
                        .foregroundStyle(KeepCleanPalette.mutedInk)
                }
                .accessibilityIdentifier("stats.level")

                KeepCleanPanel {
                    UsageStatsCard(
                        totalSessions: settings.totalCompletedSessions,
                        totalLockSeconds: settings.totalLockedSeconds
                    )
                    Divider().opacity(0.3)
                    weekChart
                }

                KeepCleanPanel {
                    Text("Achievements  \(unlocked.count)/\(Achievement.allCases.count)")
                        .font(.system(size: 15, weight: .semibold))
                    LazyVGrid(
                        columns: [GridItem(.flexible()), GridItem(.flexible())],
                        alignment: .leading, spacing: 10
                    ) {
                        ForEach(Achievement.allCases) { achievement in
                            badge(achievement, unlocked: unlocked.contains(achievement))
                        }
                    }
                }

                if !settings.sessionHistory.isEmpty {
                    KeepCleanPanel {
                        HStack {
                            Text("History")
                                .font(.system(size: 15, weight: .semibold))
                            Spacer()
                            Button("Reset stats") { confirmingReset = true }
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(KeepCleanPalette.danger)
                                .buttonStyle(.plain)
                        }
                        SessionHistoryView(sessions: settings.sessionHistory)
                    }
                }
            }
        }
        .confirmationDialog(
            "Reset all stats, streaks and achievements?", isPresented: $confirmingReset
        ) {
            Button("Reset", role: .destructive) { settings.resetStats() }
        }
    }

    @State private var confirmingReset = false

    private var weekChart: some View {
        let calendar = Calendar.current
        let days = (0..<7).reversed().compactMap {
            calendar.date(byAdding: .day, value: -$0, to: Date())
        }
        let keys = days.map { CleaningProgress.dayKey($0) }
        let counts = keys.map { key in
            settings.sessionHistory.filter { CleaningProgress.dayKey($0.startedAt) == key }.count
        }
        let peak = max(counts.max() ?? 0, 1)

        return HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                VStack(spacing: 4) {
                    Capsule()
                        .fill(
                            counts[index] > 0 ? KeepCleanPalette.teal : KeepCleanPalette.border
                        )
                        .frame(width: 14, height: 4 + 40 * CGFloat(counts[index]) / CGFloat(peak))
                    Text(calendar.veryShortWeekdaySymbols[calendar.component(.weekday, from: day) - 1])
                        .font(KeepCleanType.caption)
                        .foregroundStyle(KeepCleanPalette.mutedInk)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(keys[index]): \(counts[index]) sessions")
            }
        }
        .frame(height: 64, alignment: .bottom)
    }

    private func badge(_ achievement: Achievement, unlocked: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: unlocked ? achievement.icon : "lock")
                .frame(width: 30, height: 30)
                .background(
                    Circle().fill(
                        unlocked ? KeepCleanPalette.tealSoft : KeepCleanPalette.border.opacity(0.2))
                )
                .foregroundStyle(unlocked ? KeepCleanPalette.teal : KeepCleanPalette.mutedInk)
            VStack(alignment: .leading, spacing: 1) {
                Text(achievement.title)
                    .font(.system(size: 12, weight: .semibold))
                Text(achievement.detail)
                    .font(.system(size: 10))
                    .foregroundStyle(KeepCleanPalette.mutedInk)
            }
        }
        .opacity(unlocked ? 1 : 0.6)
        .accessibilityElement(children: .combine)
        .accessibilityValue(unlocked ? "Unlocked" : "Locked")
    }
}
