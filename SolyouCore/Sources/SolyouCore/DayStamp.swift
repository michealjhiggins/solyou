import Foundation

/// A calendar day without a time of day. Streaks compare these, not timestamps.
public struct DayStamp: Hashable, Sendable, Codable, Comparable {
    public var year: Int
    public var month: Int
    public var day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public var key: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public init?(key: String) {
        let parts = key.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]),
              (1...12).contains(month),
              (1...31).contains(day) else {
            return nil
        }
        self.init(year: year, month: month, day: day)
    }

    public static func from(_ date: Date, calendar: Calendar) -> DayStamp {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return DayStamp(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    public func startDate(calendar: Calendar) -> Date {
        let parts = DateComponents(year: year, month: month, day: day)
        guard let date = calendar.date(from: parts) else {
            preconditionFailure("No calendar date for \(key)")
        }
        return date
    }

    public func adding(days: Int, calendar: Calendar) -> DayStamp {
        guard let shifted = calendar.date(byAdding: .day, value: days, to: startDate(calendar: calendar)) else {
            preconditionFailure("Could not add \(days) days to \(key)")
        }
        return DayStamp.from(shifted, calendar: calendar)
    }

    /// Inclusive.
    public func days(through end: DayStamp, calendar: Calendar) -> [DayStamp] {
        guard self <= end else { return [] }
        var cursor = self
        var result = [cursor]
        while cursor < end {
            cursor = cursor.adding(days: 1, calendar: calendar)
            result.append(cursor)
            if result.count > 20_000 { break }
        }
        return result
    }

    public static func < (lhs: DayStamp, rhs: DayStamp) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }
}
