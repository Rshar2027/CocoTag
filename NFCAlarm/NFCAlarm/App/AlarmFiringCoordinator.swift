import Foundation
import SwiftData
import UserNotifications

/// Tracks the currently-firing alarm. The notification delegate calls
/// `present(alarmID:firedAt:)` when the user taps an alarm notification,
/// which routes the root view to `ActiveAlarmView`.
@MainActor
@Observable
final class AlarmFiringCoordinator {
    struct ActiveFire {
        let alarm: Alarm
        let firedAt: Date
    }

    var activeFire: ActiveFire?
    /// Set by the app once the SwiftData container is available so we can
    /// resolve alarm IDs to model objects on notification delivery.
    var modelContext: ModelContext?

    func present(alarmID: UUID, firedAt: Date) {
        guard let context = modelContext else { return }
        let descriptor = FetchDescriptor<Alarm>(
            predicate: #Predicate { $0.id == alarmID }
        )
        if let alarm = try? context.fetch(descriptor).first {
            self.activeFire = ActiveFire(alarm: alarm, firedAt: firedAt)
        }
    }

    func dismiss() {
        activeFire = nil
    }
}

/// Glues UNUserNotificationCenter into the coordinator. Object lifetime is
/// managed by the App scene; the proxy is intentionally non-@Observable
/// because UNUserNotificationCenter delegates from a background queue.
final class NotificationDelegateProxy: NSObject, UNUserNotificationCenterDelegate {
    weak var firingCoordinator: AlarmFiringCoordinator?

    /// When a notification fires while the app is in the foreground, present
    /// it as a banner — and also route into the active alarm screen.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        handle(notification: notification.request)
        completionHandler([.banner, .sound, .list])
    }

    /// User tapped the notification (or its "Open to dismiss" action).
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        handle(notification: response.notification.request)
        completionHandler()
    }

    private func handle(notification request: UNNotificationRequest) {
        guard request.content.categoryIdentifier == AlarmScheduler.activeAlarmCategory,
              let alarmIDString = request.content.userInfo[AlarmScheduler.alarmIDKey] as? String,
              let alarmID = UUID(uuidString: alarmIDString) else { return }
        let firedAt: Date
        if let interval = request.content.userInfo[AlarmScheduler.firedAtKey] as? TimeInterval {
            firedAt = Date(timeIntervalSince1970: interval)
        } else {
            firedAt = .now
        }
        Task { @MainActor in
            firingCoordinator?.present(alarmID: alarmID, firedAt: firedAt)
        }
    }
}
