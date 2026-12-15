import Foundation

@main
enum CountdownTests {
    static func main() {
        let end = ISO8601DateFormatter().date(from: "2027-01-22T07:59:00Z")!
        precondition(Countdown.deadline == end)
        for (offset, expected) in [
            (-86400.0, "01:00:00:00"), (-3601, "00:01:00:01"),
            (-60, "00:00:01:00"), (-0.25, "00:00:00:01"),
            (0, "00:00:00:00"), (1, "00:00:00:00")
        ] {
            let result = Countdown.fields(at: end.addingTimeInterval(offset)).joined(separator: ":")
            precondition(result == expected, "Got \(result), expected \(expected)")
        }
        print("All countdown checks passed.")
    }
}
