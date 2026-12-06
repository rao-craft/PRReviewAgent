//  WHAT: Times as GitHub and git write them (`Z` or `+00:00`), read as instants for ordering, and said as UTC dates.

import Foundation

enum Dates {
    static func instant(_ iso: String?) -> Date {
        guard let iso else { return .distantPast }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: iso) { return date }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: iso) ?? .distantPast
    }

    /// `YYYY-MM-DD`, UTC.
    static func day(_ iso: String?) -> String {
        guard let iso else { return "" }
        let date = instant(iso)
        guard date != .distantPast else { return String(iso.prefix(10)) }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// `YYYY-MM-DD`, UTC, of seconds since 1970.
    static func day(epoch: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date(timeIntervalSince1970: TimeInterval(epoch)))
    }

    /// Whole days from `start` to `end`, never below 0.
    static func days(from start: String?, to end: String?) -> Int {
        let seconds = instant(end).timeIntervalSince(instant(start))
        return max(0, Int((seconds / 86_400).rounded(.down)))
    }
}
