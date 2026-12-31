import Foundation
import UserNotifications

/// All system notifications. Also presents banners while KeepClean is frontmost,
/// which macOS suppresses unless a delegate asks for them.
final class NotificationService: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationService()
    private static let reminderID = "weekly-clean-reminder"

    private var center: UNUserNotificationCenter { .current() }

    func activate() { center.delegate = self }

    func requestPermission(_ completion: @escaping @MainActor @Sendable (Bool) -> Void) {
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            Task { @MainActor in completion(granted) }
        }
    }

    func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        center.add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    /// Monday 10:00 local time. macOS delivers it even while the app is closed.
    func setWeeklyReminder(_ enabled: Bool) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.reminderID])
        guard enabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Time to clean your Mac"
        content.body = "Open KeepClean and keep your streak going."
        content.sound = .default
        var when = DateComponents()
        when.weekday = 2
        when.hour = 10
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
        center.add(
            UNNotificationRequest(identifier: Self.reminderID, content: content, trigger: trigger))
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler:
            @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
