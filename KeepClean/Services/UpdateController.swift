import Sparkle

/// Thin wrapper over Sparkle. Updates are EdDSA-verified; automatic checks are opt-in.
@MainActor
final class UpdateController: ObservableObject {
    private let controller: SPUStandardUpdaterController?

    @Published var automaticallyChecks = false {
        didSet { controller?.updater.automaticallyChecksForUpdates = automaticallyChecks }
    }

    init(enabled: Bool = !LaunchOverrides.current.useMockInputController
        && !LaunchOverrides.isRunningTests)
    {
        controller =
            enabled
            ? SPUStandardUpdaterController(
                startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
            : nil
        automaticallyChecks = controller?.updater.automaticallyChecksForUpdates ?? false
    }

    var isAvailable: Bool { controller != nil }

    func checkForUpdates() { controller?.checkForUpdates(nil) }
}
