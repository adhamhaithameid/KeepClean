import AppIntents

// Siri and Shortcuts actions (macOS 13+). Each one opens the app, because the
// input lock lives only as long as the app process.

@available(macOS 13.0, *)
struct StartFullCleanIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Full Clean"
    static let description = IntentDescription(
        "Disables the built-in keyboard and trackpad for a timed clean.")
    static let openAppWhenRun = true

    @Parameter(title: "Seconds", inclusiveRange: (15, 300))
    var seconds: Int?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let model = AppEnvironment.shared
        model.selectedTab = .clean
        await model.startTimedFullClean(durationSeconds: seconds)
        let message =
            model.isTimedSessionActive
            ? model.statusMessage : model.toastMessage ?? "Another session is already active."
        return .result(dialog: "\(message)")
    }
}

@available(macOS 13.0, *)
struct DisableKeyboardIntent: AppIntent {
    static let title: LocalizedStringResource = "Disable Keyboard"
    static let description = IntentDescription(
        "Disables the built-in keyboard. The trackpad stays active.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let model = AppEnvironment.shared
        model.selectedTab = .clean
        if !model.isKeyboardLocked, !model.isTimedSessionActive {
            await model.toggleKeyboardLock()
        }
        let message =
            model.isKeyboardLocked
            ? model.statusMessage : model.toastMessage ?? "A full clean is already running."
        return .result(dialog: "\(message)")
    }
}

@available(macOS 13.0, *)
struct EnableInputIntent: AppIntent {
    static let title: LocalizedStringResource = "Re-enable Input"
    static let description = IntentDescription("Ends any active cleaning session.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let model = AppEnvironment.shared
        await model.handleEmergencyStop()
        return .result(dialog: "Keyboard and trackpad are enabled.")
    }
}

@available(macOS 13.0, *)
struct CleaningStatsIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Cleaning Stats"
    static let description = IntentDescription("Reports your sessions, streak and level.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let progress = AppEnvironment.shared.settings.progress
        let summary =
            "\(progress.totalSessions) sessions, \(progress.currentStreak()) day streak, level \(progress.level)."
        return .result(value: summary, dialog: "\(summary)")
    }
}

@available(macOS 13.0, *)
struct KeepCleanShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartFullCleanIntent(),
            phrases: [
                "Start a full clean with \(.applicationName)",
                "\(.applicationName) full clean",
            ],
            shortTitle: "Full Clean", systemImageName: "timer")
        AppShortcut(
            intent: DisableKeyboardIntent(),
            phrases: ["Disable my keyboard with \(.applicationName)"],
            shortTitle: "Disable Keyboard", systemImageName: "keyboard")
        AppShortcut(
            intent: EnableInputIntent(),
            phrases: ["Re-enable input with \(.applicationName)"],
            shortTitle: "Re-enable Input", systemImageName: "lock.open")
        AppShortcut(
            intent: CleaningStatsIntent(),
            phrases: ["Show my \(.applicationName) stats"],
            shortTitle: "Cleaning Stats", systemImageName: "chart.bar")
    }
}
