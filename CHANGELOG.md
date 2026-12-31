# Changelog

All notable changes to KeepClean are documented here.

## 1.1.1

### Fixed

- The window is the size of its content; 1.1.0 showed dark bars on both sides.

## 1.1.0

### Added

- Stats tab: level, day streak, 7-day chart, achievements, history. Keyboard-only sessions now count.
- Siri and Shortcuts actions (macOS 13+).
- Weekly cleaning reminder and achievement notifications.
- In-app updates (Sparkle); automatic checks are opt-in.
- Cleaning menu with keyboard shortcuts; ⌘1–⌘4 switch tabs.
- Universal, Apple silicon and Intel downloads, a `.pkg`, a Homebrew cask and an install script.
- macOS 12 Monterey support.

### Fixed

- The keyboard could stay locked if a permission was revoked mid-session.
- Notifications did not appear while the app was in front.
- Error messages vanished after 4 seconds instead of 8.
- CI reported success even when the build or tests failed.

## 1.0.0

**First public release.**

### Features

- **Disable Keyboard** — turn off the built-in keyboard while keeping the trackpad active.
- **Disable Keyboard + Trackpad** — turn off both for a configurable timer (15–180 seconds) with automatic recovery.
- **Auto-start** — optionally begin keyboard-only cleaning the moment you open the app.
- **One-time setup** — guided permission screen walks you through granting Accessibility and Input Monitoring.
- **Permission banners** — clear in-app guidance if a permission is missing or revoked.
- **Manual override** — for ad-hoc signed builds where macOS detection is unreliable, confirm permissions manually.

### Safety

- Keyboard-only mode keeps the trackpad active at all times.
- Timed mode always has a hard deadline and auto-recovers.
- Closing the window fully quits the app and restores all input.
- External keyboards and mice are never affected.

### Technical

- Built with Swift and SwiftUI, targeting macOS 13.0 (Ventura) and later.
- Uses `CGEvent` taps for keyboard blocking and `CGAssociateMouseAndMouseCursorPosition` for trackpad blocking.
- Diagnostic logging via `os.log` for troubleshooting (visible in Console.app).
- No analytics, no networking, no background processes.
