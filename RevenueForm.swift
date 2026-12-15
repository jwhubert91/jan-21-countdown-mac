import AppKit

final class RevenueButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class RevenueForm: NSViewController {
    private let date = NSDatePicker()
    private let details = NSTextField()
    private let amount = NSTextField()
    private let message = NSTextField(wrappingLabelWithString: "")
    var onSave: ((RevenueRecord) throws -> Void)?
    var onClose: (() -> Void)?

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 276, height: 226))
        func label(_ text: String, _ y: CGFloat) -> NSTextField {
            let field = NSTextField(labelWithString: text)
            field.frame = NSRect(x: 16, y: y, width: 242, height: 20)
            view.addSubview(field)
            return field
        }
        label("Add revenue", 190).font = .systemFont(ofSize: 15, weight: .semibold)
        date.datePickerStyle = .textFieldAndStepper
        date.datePickerElements = .yearMonthDay
        date.dateValue = Date()
        date.calendar = Calendar(identifier: .gregorian)
        details.placeholderString = "Optional note"
        amount.placeholderString = "0.00"
        for (index, pair) in [("Date", date as NSControl), ("Details", details), ("USD", amount)].enumerated() {
            let (name, field) = pair
            let y = CGFloat(150 - index * 34)
            label(name, y + 2).frame.size.width = 55
            field.frame = NSRect(x: 76, y: y, width: 182, height: 24)
            field.setAccessibilityLabel(name)
            view.addSubview(field)
        }
        message.frame = NSRect(x: 16, y: 43, width: 244, height: 34)
        message.font = .systemFont(ofSize: 11)
        message.textColor = .systemRed
        view.addSubview(message)
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelEntry))
        cancel.keyEquivalent = "\u{1b}"
        cancel.frame = NSRect(x: 74, y: 10, width: 80, height: 30)
        view.addSubview(cancel)
        let add = NSButton(title: "Add Revenue", target: self, action: #selector(submit))
        add.keyEquivalent = "\r"
        add.frame = NSRect(x: 151, y: 10, width: 114, height: 30)
        view.addSubview(add)
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        view.window?.makeKey()
        view.window?.makeFirstResponder(amount)
    }

    @objc private func cancelEntry() { onClose?() }

    @objc private func submit() {
        guard view.window?.makeFirstResponder(nil) != false, let onSave else { return }
        guard let cents = RevenueRecord.parseUSD(amount.stringValue) else {
            message.stringValue = "Enter a positive USD amount with up to two decimal places."
            amount.selectText(nil)
            return
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let record = RevenueRecord(date: formatter.string(from: date.dateValue),
                                   details: details.stringValue.trimmingCharacters(in: .whitespacesAndNewlines),
                                   cents: cents)
        do {
            try onSave(record)
            self.onSave = nil
            onClose?()
        } catch {
            message.stringValue = "Couldn’t save revenue. Check the local revenue file and amount."
        }
    }
}
