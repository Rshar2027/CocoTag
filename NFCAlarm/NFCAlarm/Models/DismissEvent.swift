import Foundation
import SwiftData

enum DismissMethod: Codable, Equatable, Sendable {
    case tag(UUID)
    case escapeHatch
    case snooze
    case missed

    var displayLabel: String {
        switch self {
        case .tag: "Tag"
        case .escapeHatch: "Escape hatch"
        case .snooze: "Snooze"
        case .missed: "Missed"
        }
    }
}

@Model
final class DismissEvent {
    @Attribute(.unique) var id: UUID
    var alarmID: UUID
    var alarmLabel: String
    var firedAt: Date
    var dismissedAt: Date?
    var dismissMethod: DismissMethod
    /// The tag's nickname at time of dismissal (frozen, since tags can be renamed).
    var tagNickname: String?
    /// Seconds between firedAt and dismissedAt; 300 (= 5 min) for escape, 0 for missed.
    var secondsToDismiss: Int

    init(
        id: UUID = UUID(),
        alarmID: UUID,
        alarmLabel: String,
        firedAt: Date,
        dismissedAt: Date? = nil,
        dismissMethod: DismissMethod,
        tagNickname: String? = nil,
        secondsToDismiss: Int
    ) {
        self.id = id
        self.alarmID = alarmID
        self.alarmLabel = alarmLabel
        self.firedAt = firedAt
        self.dismissedAt = dismissedAt
        self.dismissMethod = dismissMethod
        self.tagNickname = tagNickname
        self.secondsToDismiss = secondsToDismiss
    }

    /// "0:38", "5:00", etc. — matches the design's history row format.
    var durationDisplay: String {
        let m = secondsToDismiss / 60
        let s = secondsToDismiss % 60
        return "\(m):\(String(format: "%02d", s))"
    }

    var methodDisplay: String {
        switch dismissMethod {
        case .tag: return tagNickname ?? "Tag"
        case .escapeHatch: return "Escape hatch"
        case .snooze: return "Snooze"
        case .missed: return "Missed"
        }
    }

    var isEscape: Bool {
        if case .escapeHatch = dismissMethod { return true }
        return false
    }
}
