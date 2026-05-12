import Foundation
import SwiftData

@Model
final class NFCTag {
    /// The UUID written into the physical tag's NDEF payload.
    @Attribute(.unique) var id: UUID
    var nickname: String
    var dateAdded: Date
    var lastUsed: Date?
    var useCount: Int

    init(
        id: UUID = UUID(),
        nickname: String,
        dateAdded: Date = .now,
        lastUsed: Date? = nil,
        useCount: Int = 0
    ) {
        self.id = id
        self.nickname = nickname
        self.dateAdded = dateAdded
        self.lastUsed = lastUsed
        self.useCount = useCount
    }

    func recordUse(at date: Date = .now) {
        lastUsed = date
        useCount += 1
    }

    /// "today" / "Tue" / "last week" / "2 weeks ago" — matches the design's tag manager rows.
    var lastUsedDisplay: String {
        guard let lastUsed else { return "never" }
        let cal = Calendar.current
        if cal.isDateInToday(lastUsed) { return "today" }
        if cal.isDateInYesterday(lastUsed) { return "yesterday" }
        let days = cal.dateComponents([.day], from: lastUsed, to: .now).day ?? 0
        if days < 7 {
            let f = DateFormatter()
            f.dateFormat = "EEE"
            return f.string(from: lastUsed)
        }
        if days < 14 { return "last week" }
        if days < 60 { return "\(days / 7) weeks ago" }
        return "\(days / 30) months ago"
    }
}
