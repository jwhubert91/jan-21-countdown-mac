import Foundation

enum Countdown {
    // January 21 falls in Pacific Standard Time. Keep the instant fixed when traveling.
    static let deadline = ISO8601DateFormatter().date(from: "2027-01-21T23:59:00-08:00")!

    static func fields(at now: Date) -> [String] {
        let seconds = max(0, Int(ceil(deadline.timeIntervalSince(now))))
        return [seconds / 86400, seconds / 3600 % 24, seconds / 60 % 60, seconds % 60]
            .map { String(format: "%02d", $0) }
    }
}
