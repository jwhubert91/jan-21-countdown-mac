import Foundation

struct RevenueRecord: Codable, Equatable {
    let date: String
    let details: String
    let cents: Int64

    static func parseUSD(_ input: String) -> Int64? {
        var value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.first == "$" { value.removeFirst() }
        guard value.range(of: #"\A(?:(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)(?:\.[0-9]{0,2})?|\.[0-9]{1,2})\z"#,
                          options: .regularExpression) != nil else { return nil }
        let parts = value.replacingOccurrences(of: ",", with: "").components(separatedBy: ".")
        let fraction = parts.count == 2 ? parts[1] : ""
        guard let cents = Int64(parts[0] + (fraction + "00").prefix(2)), cents > 0 else { return nil }
        return cents
    }
}

struct RevenueLedger {
    static let goal: Int64 = 10_000_000
    static let location = URL.applicationSupportDirectory
        .appending(path: "January 21 Countdown/revenue.json")
    let url: URL
    private(set) var records: [RevenueRecord] = []
    private(set) var total: Int64 = 0
    var fraction: Double { min(1, Double(total) / Double(Self.goal)) }
    var displayTotal: String {
        let usd = Decimal(total) / 100
        return usd.formatted(.currency(code: "USD").locale(Locale(identifier: "en_US"))
            .precision(.fractionLength(total % 100 == 0 ? 0 : 2)))
    }

    init(url: URL = Self.location) throws {
        self.url = url
        do {
            let data = try Data(contentsOf: url)
            for record in try JSONDecoder().decode([RevenueRecord].self, from: data) {
                try append(record)
            }
        } catch CocoaError.fileReadNoSuchFile { }
    }

    private mutating func append(_ record: RevenueRecord) throws {
        guard record.cents > 0, record.cents <= Int64.max - total else {
            throw CocoaError(.coderInvalidValue)
        }
        records.append(record)
        total += record.cents
    }

    mutating func save(_ record: RevenueRecord) throws {
        var next = self
        try next.append(record)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(next.records).write(to: url, options: .atomic)
        self = next
    }
}
