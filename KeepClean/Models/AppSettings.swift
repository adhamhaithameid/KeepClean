import Combine
import Foundation

// MARK: - Session History Model

struct StoredSession: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    let mode: AppSettings.CleanMode
    let startedAt: Date
    let durationSeconds: Int

    var formattedDuration: String {
        let m = durationSeconds / 60
        let s = durationSeconds % 60
        return m > 0 ? "\(m)m \(s)s" : "\(s)s"
    }

    var formattedDate: String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: startedAt, relativeTo: Date())
    }
}

// MARK: - App Settings

@MainActor
final class AppSettings: ObservableObject {
    static let defaultDurationSeconds = 60
    static let minimumDurationSeconds = 15
    static let maximumDurationSeconds = 300

    private enum Keys {
        static let duration = "fullCleanDurationSeconds"
        static let autoStart = "autoStartKeyboardDisableOnLaunch"
        static let setupCompleted = "permissionSetupCompleted"
        static let lastUsedMode = "lastUsedCleanMode"
        static let soundsEnabled = "soundEffectsEnabled"
        static let notificationsOn = "sessionNotificationsEnabled"
        static let sessionHistory = "sessionHistoryJSON"
        static let totalSessions = "totalCompletedSessions"
        static let totalLockSeconds = "totalLockedSeconds"
        static let emergencyStopEnabled = "emergencyStopEnabled"
        static let weeklyReminder = "weeklyCleanReminderEnabled"
        static let cleanDays = "cleanDayKeys"
    }

    private let userDefaults: UserDefaults

    // MARK: - Settings

    @Published var fullCleanDurationSeconds: Int {
        didSet {
            let clamped = Self.clamp(fullCleanDurationSeconds)
            if fullCleanDurationSeconds != clamped {
                fullCleanDurationSeconds = clamped
                return
            }
            userDefaults.set(clamped, forKey: Keys.duration)
        }
    }

    @Published var autoStartKeyboardDisableOnLaunch: Bool {
        didSet { userDefaults.set(autoStartKeyboardDisableOnLaunch, forKey: Keys.autoStart) }
    }

    @Published var setupCompleted: Bool {
        didSet { userDefaults.set(setupCompleted, forKey: Keys.setupCompleted) }
    }

    enum CleanMode: String, Codable {
        case keyboard = "keyboard"
        case timed = "timed"
    }

    @Published var lastUsedCleanMode: CleanMode {
        didSet { userDefaults.set(lastUsedCleanMode.rawValue, forKey: Keys.lastUsedMode) }
    }

    @Published var soundsEnabled: Bool {
        didSet { userDefaults.set(soundsEnabled, forKey: Keys.soundsEnabled) }
    }

    @Published var notificationsEnabled: Bool {
        didSet { userDefaults.set(notificationsEnabled, forKey: Keys.notificationsOn) }
    }

    @Published var emergencyStopEnabled: Bool {
        didSet { userDefaults.set(emergencyStopEnabled, forKey: Keys.emergencyStopEnabled) }
    }

    @Published var weeklyReminderEnabled: Bool {
        didSet { userDefaults.set(weeklyReminderEnabled, forKey: Keys.weeklyReminder) }
    }

    /// Kept apart from `sessionHistory`, which holds only the last 100 sessions.
    @Published private(set) var cleanDays: Set<String> {
        didSet { userDefaults.set(cleanDays.sorted(), forKey: Keys.cleanDays) }
    }

    var progress: CleaningProgress {
        CleaningProgress(
            totalSessions: totalCompletedSessions, totalSeconds: totalLockedSeconds,
            cleanDays: cleanDays)
    }

    // MARK: - Session History

    @Published var sessionHistory: [StoredSession] {
        didSet { saveSessionHistory() }
    }

    @Published var totalCompletedSessions: Int {
        didSet { userDefaults.set(totalCompletedSessions, forKey: Keys.totalSessions) }
    }

    @Published var totalLockedSeconds: Int {
        didSet { userDefaults.set(totalLockedSeconds, forKey: Keys.totalLockSeconds) }
    }

    // MARK: - Init

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        let duration =
            userDefaults.object(forKey: Keys.duration) as? Int ?? Self.defaultDurationSeconds
        self.fullCleanDurationSeconds = Self.clamp(duration)

        self.autoStartKeyboardDisableOnLaunch =
            userDefaults.object(forKey: Keys.autoStart) as? Bool ?? false

        self.setupCompleted =
            userDefaults.object(forKey: Keys.setupCompleted) as? Bool ?? false

        let modeRaw = userDefaults.string(forKey: Keys.lastUsedMode) ?? CleanMode.keyboard.rawValue
        self.lastUsedCleanMode = CleanMode(rawValue: modeRaw) ?? .keyboard

        self.soundsEnabled =
            userDefaults.object(forKey: Keys.soundsEnabled) as? Bool ?? true
        self.notificationsEnabled = userDefaults.bool(forKey: Keys.notificationsOn)
        self.emergencyStopEnabled =
            userDefaults.object(forKey: Keys.emergencyStopEnabled) as? Bool ?? true

        self.weeklyReminderEnabled = userDefaults.bool(forKey: Keys.weeklyReminder)
        self.totalCompletedSessions = userDefaults.integer(forKey: Keys.totalSessions)
        self.totalLockedSeconds = userDefaults.integer(forKey: Keys.totalLockSeconds)

        let history =
            userDefaults.data(forKey: Keys.sessionHistory)
            .flatMap { try? JSONDecoder().decode([StoredSession].self, from: $0) } ?? []
        self.sessionHistory = history

        // Upgrades from 1.0 have history but no day list yet; seed it so streaks start right.
        self.cleanDays = Set(
            userDefaults.stringArray(forKey: Keys.cleanDays)
                ?? history.map { CleaningProgress.dayKey($0.startedAt) })

        userDefaults.set(self.fullCleanDurationSeconds, forKey: Keys.duration)
        userDefaults.set(self.autoStartKeyboardDisableOnLaunch, forKey: Keys.autoStart)
    }

    // MARK: - Session Tracking

    func recordCompletedSession(mode: CleanMode, durationSeconds: Int) {
        let session = StoredSession(
            id: UUID(), mode: mode,
            startedAt: Date(), durationSeconds: durationSeconds
        )
        sessionHistory.insert(session, at: 0)
        if sessionHistory.count > 100 { sessionHistory = Array(sessionHistory.prefix(100)) }
        cleanDays.insert(CleaningProgress.dayKey(session.startedAt))
        totalCompletedSessions += 1
        totalLockedSeconds += durationSeconds
    }

    func resetStats() {
        sessionHistory = []
        cleanDays = []
        totalCompletedSessions = 0
        totalLockedSeconds = 0
    }

    // MARK: - Helpers

    private func saveSessionHistory() {
        if let data = try? JSONEncoder().encode(sessionHistory) {
            userDefaults.set(data, forKey: Keys.sessionHistory)
        }
    }

    private static func clamp(_ value: Int) -> Int {
        min(max(value, minimumDurationSeconds), maximumDurationSeconds)
    }
}
