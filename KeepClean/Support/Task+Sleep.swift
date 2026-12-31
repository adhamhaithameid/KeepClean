extension Task where Success == Never, Failure == Never {
    /// `Task.sleep(for:)` needs macOS 13; this app still supports 12.
    static func sleep(seconds: Double) async throws {
        try await sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
}
