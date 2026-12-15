import AppKit

final class RevenueButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func draw(_ dirtyRect: NSRect) {
        let gold = WidgetPalette(effectiveAppearance).gold
        let inset: CGFloat = isHighlighted ? 5 : 4
        gold.setFill()
        NSBezierPath(ovalIn: bounds.insetBy(dx: inset, dy: inset)).fill()
        NSColor(srgbRed: 0.26, green: 0.17, blue: 0.47, alpha: 1).setFill()
        for (w, h): (CGFloat, CGFloat) in [(12, 2), (2, 12)] {
            let rect = NSRect(x: bounds.midX - w / 2, y: bounds.midY - h / 2, width: w, height: h)
            NSBezierPath(roundedRect: rect, xRadius: 1, yRadius: 1).fill()
        }
    }
}

private final class RevenueCard: NSView {
    var wells: [NSRect] = []
    weak var addButton: NSButton?
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let palette = WidgetPalette(effectiveAppearance)
        let card = NSBezierPath(roundedRect: bounds, xRadius: 17, yRadius: 17)
        palette.gradient?.draw(in: card, angle: -25)
        for rect in wells {
            let path = NSBezierPath(roundedRect: rect, xRadius: 9, yRadius: 9)
            NSColor.black.withAlphaComponent(0.21).setFill()
            path.fill()
            NSColor.white.withAlphaComponent(0.26).setStroke()
            path.stroke()
        }
        NSColor.white.withAlphaComponent(0.18).setFill()
        NSRect(x: 18, y: bounds.height - 98, width: bounds.width - 36, height: 1).fill()

        // Paint the action with the card so AppKit's default-button tint can't alter it.
        guard let addButton else { return }
        let inset: CGFloat = addButton.isHighlighted ? 1 : 0
        let rect = addButton.frame.insetBy(dx: inset, dy: inset)
        palette.gold.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10).fill()
        let text = NSAttributedString(string: addButton.title, attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .bold),
            .foregroundColor: NSColor(srgbRed: 0.17, green: 0.10, blue: 0.32, alpha: 1)
        ])
        text.draw(at: NSPoint(x: rect.midX - text.size().width / 2,
                              y: rect.midY - text.size().height / 2))
    }
}

private final class AddButton: NSButton {
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    override func highlight(_ flag: Bool) {
        super.highlight(flag)
        superview?.needsDisplay = true
    }
}

final class RevenueForm: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    private let date = NSDatePicker()
    private let details = NSTextField()
    private let amount = NSTextField()
    private let message = NSTextField(wrappingLabelWithString: "")
    var onSave: ((RevenueRecord) throws -> Void)?
    var onClose: (() -> Void)?

    var records: [RevenueRecord] = []
    private let history = NSTableView()
    private let dateFormat: DateFormatter = {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd"
        return format
    }()

    override func loadView() {
        let width: CGFloat = 496
        let listHeight = CGFloat(max(1, min(records.count, 4))) * 32
        let height = listHeight + 114
        let card = RevenueCard(frame: NSRect(x: 0, y: 0, width: width, height: height))
        view = card
        let inputsY = height - 66
        date.datePickerStyle = .textField
        date.datePickerElements = .yearMonthDay
        date.presentsCalendarOverlay = true
        date.calendar = Calendar(identifier: .gregorian)
        date.dateValue = Date()
        date.isBezeled = false
        date.isBordered = false
        date.drawsBackground = false
        date.textColor = .white
        for (field, hint) in [(details, "Optional note"), (amount, "0.00")] {
            field.isBezeled = false
            field.isBordered = false
            field.drawsBackground = false
            field.textColor = .white
            field.placeholderAttributedString = NSAttributedString(string: hint, attributes: [
                .foregroundColor: NSColor.white.withAlphaComponent(0.67)
            ])
        }
        amount.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        amount.alignment = .right
        let inputs: [(String, NSControl, CGFloat, CGFloat)] = [
            ("Date", date, 18, 114), ("Details", details, 140, 154), ("USD", amount, 302, 104)
        ]
        for (name, field, x, w) in inputs {
            let label = NSTextField(labelWithString: name.uppercased())
            label.frame = NSRect(x: x + 3, y: inputsY + 38, width: w, height: 16)
            label.font = .systemFont(ofSize: 10, weight: .bold)
            label.textColor = NSColor(name: nil) { WidgetPalette($0).gold }
            view.addSubview(label)
            card.wells.append(NSRect(x: x, y: inputsY, width: w, height: 34))
            field.frame = NSRect(x: x + 6, y: inputsY + 7, width: w - 12, height: 20)
            // Keep the insertion caret visible on both dark-tinted field backgrounds.
            field.appearance = NSAppearance(named: .darkAqua)
            field.setAccessibilityLabel(name)
            view.addSubview(field)
        }
        let add = AddButton(frame: NSRect(x: 414, y: inputsY, width: 64, height: 34))
        add.title = "Add"
        add.target = self
        add.action = #selector(submit)
        add.isBordered = false
        add.isTransparent = true
        card.addButton = add
        add.setAccessibilityLabel("Add revenue")
        add.keyEquivalent = "\r"
        view.addSubview(add)
        message.frame = NSRect(x: 16, y: listHeight + 22, width: width - 32, height: 18)
        message.font = .systemFont(ofSize: 11, weight: .medium)
        message.textColor = NSColor.white.withAlphaComponent(0.78)
        message.stringValue = records.count == 1 ? "1 entry" : "\(records.count) entries"
        view.addSubview(message)
        if records.isEmpty {
            let empty = NSTextField(labelWithString: "No revenue recorded yet")
            empty.alignment = .center
            empty.textColor = NSColor.white.withAlphaComponent(0.78)
            empty.frame = NSRect(x: 16, y: 18, width: width - 32, height: 18)
            view.addSubview(empty)
            return
        }
        let scroll = NSScrollView(frame: NSRect(x: 16, y: 12, width: width - 32, height: listHeight))
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = false
        history.headerView = nil
        history.style = .plain
        history.backgroundColor = .clear
        history.intercellSpacing = .zero
        history.rowHeight = 32
        history.selectionHighlightStyle = .none
        history.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
        history.setAccessibilityLabel("Revenue history")
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("record"))
        column.width = scroll.contentSize.width
        history.addTableColumn(column)
        history.dataSource = self
        history.delegate = self
        scroll.documentView = history
        view.addSubview(scroll)
        history.reloadData()
        history.sizeLastColumnToFit()
    }

    func numberOfRows(in tableView: NSTableView) -> Int { records.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let record = records[row]
        let width = tableColumn?.width ?? tableView.bounds.width
        let cell = NSView(frame: NSRect(x: 0, y: 0, width: width, height: 32))
        let dateText = dateFormat.date(from: record.date)?.formatted(date: .abbreviated, time: .omitted)
            ?? record.date
        let usd = (Decimal(record.cents) / 100).formatted(.currency(code: "USD").locale(Locale(identifier: "en_US")))
        let day = NSTextField(labelWithString: dateText)
        day.textColor = NSColor.white.withAlphaComponent(0.8)
        day.frame = NSRect(x: 0, y: 7, width: 109, height: 18)
        let note = NSTextField(labelWithString: record.details.isEmpty ? "—" : record.details)
        note.textColor = .white
        note.frame = NSRect(x: 124, y: 7, width: width - 247, height: 18)
        note.autoresizingMask = .width
        let value = NSTextField(labelWithString: usd)
        value.textColor = .white
        value.font = .monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        value.alignment = .right
        value.frame = NSRect(x: width - 119, y: 7, width: 115, height: 18)
        value.autoresizingMask = .minXMargin
        for field in [day, note, value] {
            field.lineBreakMode = .byTruncatingTail
            field.toolTip = field.stringValue
            cell.addSubview(field)
        }
        return cell
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        view.window?.makeKey()
        view.window?.makeFirstResponder(amount)
    }

    override func cancelOperation(_ sender: Any?) { onClose?() }

    @objc private func submit() {
        guard view.window?.makeFirstResponder(nil) != false, let onSave else { return }
        guard let cents = RevenueRecord.parseUSD(amount.stringValue) else {
            message.textColor = NSColor(srgbRed: 1, green: 0.84, blue: 0.67, alpha: 1)
            message.stringValue = "Enter a positive USD amount with up to two decimal places."
            amount.selectText(nil)
            return
        }
        let record = RevenueRecord(date: dateFormat.string(from: date.dateValue),
                                   details: details.stringValue.trimmingCharacters(in: .whitespacesAndNewlines),
                                   cents: cents)
        do {
            try onSave(record)
            self.onSave = nil
            onClose?()
        } catch {
            message.textColor = NSColor(srgbRed: 1, green: 0.84, blue: 0.67, alpha: 1)
            message.stringValue = "Couldn’t save revenue. Check the local revenue file and amount."
        }
    }
}
