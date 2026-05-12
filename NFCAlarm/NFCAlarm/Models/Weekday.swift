import Foundation

enum Weekday: Int, Codable, CaseIterable, Identifiable, Sendable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    var id: Int { rawValue }

    /// One-letter label in Sunday-first order: S M T W T F S.
    var shortLabel: String {
        switch self {
        case .sunday: "S"
        case .monday: "M"
        case .tuesday: "T"
        case .wednesday: "W"
        case .thursday: "T"
        case .friday: "F"
        case .saturday: "S"
        }
    }

    static let weekdays: Set<Weekday> = [.monday, .tuesday, .wednesday, .thursday, .friday]
    static let weekend: Set<Weekday> = [.saturday, .sunday]
    static let everyDay: Set<Weekday> = Set(Weekday.allCases)
}

extension Set where Element == Weekday {
    /// Human label matching the design's alarm-row meta text.
    var displayLabel: String {
        if isEmpty { return "Once" }
        if self == Weekday.everyDay { return "Every day" }
        if self == Weekday.weekdays { return "Weekdays" }
        if self == Weekday.weekend { return "Weekends" }
        return "Custom"
    }
}
