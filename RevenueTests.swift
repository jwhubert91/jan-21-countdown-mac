import Foundation

@main
enum RevenueTests {
    static func main() throws {
        for bad in ["", "0", "-1", "0.0001", "abc", "12,00", "1.2.3", "1e7", "$"] {
            precondition(RevenueRecord.parseUSD(bad) == nil)
        }
        precondition(RevenueRecord.parseUSD(" $1,234.56 ") == 123456)
        precondition(RevenueRecord.parseUSD("123.4") == 12340)
        precondition(RevenueRecord.parseUSD(".01") == 1)
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        var ledger = try RevenueLedger(url: url)
        precondition(ledger.displayTotal == "$0" && ledger.fraction == 0)
        let first = RevenueRecord(date: "2026-12-01", details: "Consulting", cents: 123456)
        try ledger.save(first)
        ledger = try RevenueLedger(url: url)
        precondition(ledger.records == [first] && ledger.displayTotal == "$1,234.56")
        precondition(ledger.fraction == 0.0123456)
        try ledger.save(RevenueRecord(date: "2026-12-02", details: "", cents: 9876544))
        precondition(ledger.fraction == 1 && ledger.displayTotal == "$100,000")
        try ledger.save(first)
        ledger = try RevenueLedger(url: url)
        precondition(ledger.fraction == 1 && ledger.displayTotal == "$101,234.56")
        try Data("broken".utf8).write(to: url)
        do {
            _ = try RevenueLedger(url: url)
            fatalError("Invalid file should report an error")
        } catch is DecodingError { }
        print("Revenue tests passed.")
    }
}
