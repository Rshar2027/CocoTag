import Foundation
import SwiftData

@Model
final class Alarm {
    @Attribute(.unique) var id: UUID
    /// Only hour and minute matter. Calendar normalizes to today at the chosen time.
    var hour: Int
    var minute: Int
    var repeatDays: Set<Weekday>
    var label: String
    var soundName: String
    /// Which tags can dismiss it. Empty means any registered tag dismisses.
    var allowedTagIDs: [UUID]
    var isActive: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        hour: Int,
        minute: Int,
        repeatDays: Set<Weekday> = Weekday.weekdays,
        label: String = "Wake up",
        soundName: String = "marimba",
        allowedTagIDs: [UUID] = [],
        isActive: Bool = true,
        createdAt: Date = .now
    ) {
        self.id = id
        self.hour = hour
        self.minute = minute
        self.repeatDays = repeatDays
        self.label = label
        self.soundName = soundName
        self.allowedTagIDs = allowedTagIDs
        self.isActive = isActive
        self.createdAt = createdAt
    }

    /// "06:47" — matches the design's alarm-row time format.
    var timeString: String {
        String(format: "%02d:%02d", hour, minute)
    }

    /// "6:47 AM" — used on the active alarm screen and editor.
    var displayTime: String {
        let dc = DateComponents(hour: hour, minute: minute)
        if let date = Calendar.current.date(from: dc) {
            let f = DateFormatter()
            f.dateFormat = "h:mm a"
            return f.string(from: date)
        }
        return timeString
    }

    /// Whether a given UUID is allowed to dismiss this alarm.
    /// Empty allow-list means any registered tag works.
    func acceptsTagID(_ id: UUID, registeredIDs: Set<UUID>) -> Bool {
        if !registeredIDs.contains(id) { return false }
        return allowedTagIDs.isEmpty || allowedTagIDs.contains(id)
    }
}
