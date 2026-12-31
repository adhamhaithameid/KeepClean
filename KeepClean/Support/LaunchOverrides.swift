import Foundation

struct LaunchOverrides {
    let useMockInputController: Bool
    let forceAutoStartOn: Bool
    let forceTimedFullCleanOn: Bool

    init(
        useMockInputController: Bool,
        forceAutoStartOn: Bool,
        forceTimedFullCleanOn: Bool
    ) {
        self.useMockInputController = useMockInputController
        self.forceAutoStartOn = forceAutoStartOn
        self.forceTimedFullCleanOn = forceTimedFullCleanOn
    }

    init(arguments: [String]) {
        // UI tests pass "-FLAG YES": AppKit reads a bare argument as a file to open,
        // and SwiftUI then shows no window.
        let arguments = arguments.map { $0.hasPrefix("-") ? String($0.dropFirst()) : $0 }
        self.init(
            useMockInputController: arguments.contains("UITEST_MOCK_INPUT"),
            forceAutoStartOn: arguments.contains("UITEST_AUTOSTART_ON"),
            forceTimedFullCleanOn: arguments.contains("UITEST_FULL_CLEAN_ON")
        )
    }

    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    static var current: LaunchOverrides {
        LaunchOverrides(arguments: ProcessInfo.processInfo.arguments)
    }
}
