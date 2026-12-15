import AppKit

final class ClockFace: NSView {
    static let size = NSSize(width: 252, height: 172)
    static let addButton = NSRect(x: 204, y: 119, width: 34, height: 34)
    var ledger: RevenueLedger? { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    private func label(_ text: String, x: CGFloat, y: CGFloat, font: NSFont,
                       color: NSColor, spacing: CGFloat = 0) {
        let string = NSAttributedString(string: text, attributes: [
            .font: font, .foregroundColor: color, .kern: spacing
        ])
        let size = string.size()
        string.draw(at: NSPoint(x: x - size.width / 2, y: y - size.height / 2))
    }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5),
                                 xRadius: 20, yRadius: 20)
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let top = dark
            ? NSColor(srgbRed: 0.07, green: 0.12, blue: 0.24, alpha: 0.95)
            : NSColor(srgbRed: 0.19, green: 0.39, blue: 0.67, alpha: 0.95)
        let bottom = dark
            ? NSColor(srgbRed: 0.17, green: 0.10, blue: 0.28, alpha: 0.95)
            : NSColor(srgbRed: 0.34, green: 0.23, blue: 0.60, alpha: 0.95)
        let gold = dark
            ? NSColor(srgbRed: 1, green: 0.81, blue: 0.53, alpha: 1)
            : NSColor(srgbRed: 1, green: 0.9, blue: 0.59, alpha: 1)
        let digits = dark ? NSColor(white: 0.91, alpha: 1) : .white
        NSGradient(starting: top, ending: bottom)?.draw(in: shape, angle: 25)
        NSColor.white.withAlphaComponent(dark ? 0.18 : 0.32).setStroke()
        shape.stroke()

        label("JANUARY 21, 2027", x: bounds.midX, y: 22, font: .systemFont(ofSize: 11, weight: .semibold),
              color: gold, spacing: 1.3)

        let fields = Countdown.fields(at: Date())
        let units = ["DAYS", "HRS", "MIN", "SEC"]
        for i in fields.indices {
            let x = 42 + CGFloat(i) * 56
            if i > 0 {
                gold.withAlphaComponent(0.75).setFill()
                for y in [50, 60] {
                    NSBezierPath(ovalIn: NSRect(x: x - 29.5, y: CGFloat(y), width: 3, height: 3)).fill()
                }
            }
            label(fields[i], x: x, y: 56, font: .monospacedDigitSystemFont(ofSize: 33, weight: .medium),
                  color: digits)
            label(units[i], x: x, y: 87, font: .systemFont(ofSize: 10, weight: .semibold),
                  color: NSColor.white.withAlphaComponent(dark ? 0.70 : 0.88), spacing: 1.1)
        }

        NSColor.white.withAlphaComponent(0.19).setFill()
        NSRect(x: 20, y: 106, width: 212, height: 1).fill()
        let small = NSFont.systemFont(ofSize: 10, weight: .semibold)
        label("REVENUE", x: 48, y: 125, font: small, color: gold, spacing: 0.8)
        let amount = ledger.map { $0.displayTotal + " / $100,000" } ?? "Unavailable"
        var fontSize: CGFloat = 12
        while fontSize > 9 && (amount as NSString).size(withAttributes: [
            .font: NSFont.systemFont(ofSize: fontSize, weight: .medium)
        ]).width > 117 { fontSize -= 0.5 }
        let value = NSAttributedString(string: amount, attributes: [
            .font: NSFont.systemFont(ofSize: fontSize, weight: .medium), .foregroundColor: digits
        ])
        value.draw(at: NSPoint(x: 195 - value.size().width, y: 125 - value.size().height / 2))

        let track = NSRect(x: 20, y: 141, width: 175, height: 8)
        NSColor.white.withAlphaComponent(0.2).setFill()
        NSBezierPath(roundedRect: track, xRadius: 4, yRadius: 4).fill()
        if let ledger, ledger.total > 0 {
            var fill = track
            fill.size.width = max(2, track.width * ledger.fraction)
            gold.setFill()
            NSBezierPath(roundedRect: fill, xRadius: min(4, fill.width / 2), yRadius: 4).fill()
        }
        let button = Self.addButton
        gold.setFill()
        NSBezierPath(ovalIn: button.insetBy(dx: 4, dy: 4)).fill()
        bottom.setFill()
        for (w, h): (CGFloat, CGFloat) in [(12, 2), (2, 12)] {
            let rect = NSRect(x: button.midX - w / 2, y: button.midY - h / 2, width: w, height: h)
            NSBezierPath(roundedRect: rect, xRadius: 1, yRadius: 1).fill()
        }
    }
}
