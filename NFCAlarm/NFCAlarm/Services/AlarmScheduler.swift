import Foundation
import UserNotifications
import UIKit

/// Wraps UNUserNotificationCenter for scheduling alarms and the
/// `ACTIVE_ALARM` category that surfaces the "Open to dismiss" action.
///
/// Per build plan §7: one `UNNotificationRequest` per fire. Repeats are
/// expanded into the next 7 days rolling.
@MainActor
@Observable
final class AlarmScheduler {

    static let activeAlarmCategory = "ACTIVE_ALARM"
    static let openActionID = "OPEN_TO_DISMISS"
    static let alarmIDKey = "alarmID"
    static let firedAtKey = "firedAt"

    private(set) var permissionStatus: UNAuthorizationStatus = .notDetermined
    private(set) var criticalAlertsAllowed: Bool = false

    init() {
        registerCategory()
        Task { await refreshStatus() }
    }

    // MARK: Permissions

    func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        var options: UNAuthorizationOptions = [.alert, .badge, .sound]
        // Critical alerts is a separately-granted entitlement. Requesting it when
        // not entitled is a no-op rather than an error.
        options.insert(.criticalAlert)
        do {
            let granted = try await center.requestAuthorization(options: options)
            await refreshStatus()
            return granted
        } catch {
            return false
        }
    }

    func refreshStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        self.permissionStatus = settings.authorizationStatus
        self.criticalAlertsAllowed = settings.criticalAlertSetting == .enabled
    }

    // MARK: Category registration

    private func registerCategory() {
        let openAction = UNNotificationAction(
            identifier: Self.openActionID,
            title: "Open to dismiss",
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: Self.activeAlarmCategory,
            actions: [openAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    // MARK: Scheduling

    func reschedule(all alarms: [Alarm]) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for alarm in alarms where alarm.isActive {
            await schedule(alarm)
        }
    }

    func schedule(_ alarm: Alarm) async {
        let center = UNUserNotificationCenter.current()
        let firingDates = nextSevenFiringDates(for: alarm, from: .now)
        for fireDate in firingDates {
            let request = buildRequest(for: alarm, fireDate: fireDate)
            try? await center.add(request)
        }
    }

    func cancel(_ alarm: Alarm) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let ids = requests
                .filter { $0.content.userInfo[Self.alarmIDKey] as? String == alarm.id.uuidString }
                .map(\.identifier)
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    // MARK: Internals

    private func buildRequest(for alarm: Alarm, fireDate: Date) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = alarm.label.isEmpty ? "Alarm" : alarm.label
        content.body = "Scan your tag to stop the alarm."
        content.categoryIdentifier = Self.activeAlarmCategory
        content.userInfo = [
            Self.alarmIDKey: alarm.id.uuidString,
            Self.firedAtKey: fireDate.timeIntervalSince1970
        ]

        // Loudest sound we're allowed to use. Critical sound only takes effect
        // if the user has granted the entitlement (Spike C); otherwise iOS
        // silently downgrades to the regular sound.
        let soundFile = "\(alarm.soundName).caf"
        if criticalAlertsAllowed {
            content.sound = UNNotificationSound.criticalSoundNamed(
                UNNotificationSoundName(soundFile),
                withAudioVolume: 1.0
            )
        } else {
            content.sound = UNNotificationSound(named: UNNotificationSoundName(soundFile))
        }
        content.interruptionLevel = .timeSensitive

        let comps = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)

        let identifier = "\(alarm.id.uuidString)-\(Int(fireDate.timeIntervalSince1970))"
        return UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )
    }

    /// Returns up to seven concrete fire dates for the next week, honoring
    /// `repeatDays` (empty = one-shot at the next occurrence).
    private func nextSevenFiringDates(for alarm: Alarm, from now: Date) -> [Date] {
        var results: [Date] = []
        let cal = Calendar.current
        // Cap at 14 days lookahead just to be safe with empty repeat day sets.
        let lookAhead = alarm.repeatDays.isEmpty ? 1 : 7
        var added = 0
        var day = 0
        while added < lookAhead && day < 14 {
            guard let candidate = cal.date(
                bySettingHour: alarm.hour,
                minute: alarm.minute,
                second: 0,
                of: cal.date(byAdding: .day, value: day, to: now) ?? now
            ) else { day += 1; continue }
            if candidate <= now { day += 1; continue }

            if alarm.repeatDays.isEmpty {
                results.append(candidate)
                added += 1
            } else {
                let weekday = cal.component(.weekday, from: candidate)
                if let wd = Weekday(rawValue: weekday), alarm.repeatDays.contains(wd) {
                    results.append(candidate)
                    added += 1
                }
            }
            day += 1
        }
        return results
    }
}
