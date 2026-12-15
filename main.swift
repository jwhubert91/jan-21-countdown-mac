import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let panel = NSPanel(contentRect: NSRect(origin: .zero, size: ClockFace.size),
                                styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let face = ClockFace(frame: NSRect(origin: .zero, size: ClockFace.size))
    private let popover = NSPopover()
    private let buttonPanel = NSPanel(contentRect: ClockFace.addButton,
                                      styleMask: [.borderless, .nonactivatingPanel],
                                      backing: .buffered, defer: false)
    private let plus = RevenueButton(frame: NSRect(origin: .zero, size: ClockFace.addButton.size))
    private enum Position: String, CaseIterable {
        case topLeft = "Top Left", topCenter = "Top Center", topRight = "Top Right"
        case bottomLeft = "Bottom Left", bottomRight = "Bottom Right"
    }
    private var position: Position {
        get { Position(rawValue: UserDefaults.standard.string(forKey: "position") ?? "") ?? .topCenter }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "position") }
    }
    private var timer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        face.ledger = try? RevenueLedger()
        panel.contentView = face
        // Keep the desktop click-through except for the small hit area over the plus.
        buttonPanel.isOpaque = false
        buttonPanel.backgroundColor = .clear
        buttonPanel.ignoresMouseEvents = false
        buttonPanel.hasShadow = false
        buttonPanel.hidesOnDeactivate = false
        // Finder receives desktop clicks at the icon level, above the wallpaper.
        buttonPanel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        buttonPanel.collectionBehavior = panel.collectionBehavior
        plus.isBordered = false
        plus.title = "Add revenue"
        plus.toolTip = "Add revenue"
        plus.target = self
        plus.action = #selector(toggleRevenue)
        buttonPanel.contentView = plus
        popover.behavior = .transient
        popover.animates = true
        placePanel()
        panel.orderFrontRegardless()
        buttonPanel.orderFrontRegardless()
        item.button?.image = NSImage(systemSymbolName: "hourglass", accessibilityDescription: "January 21 Countdown")
        item.button?.toolTip = "January 21, 2027 at 11:59 PM Pacific"
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(refresh),
            name: NSWorkspace.didWakeNotification, object: nil)
        refresh()
    }

    @objc private func refresh() {
        timer?.invalidate()
        panel.contentView?.needsDisplay = true
        let now = Date()
        guard now < Countdown.deadline else { return }
        let next = Date(timeIntervalSince1970: floor(now.timeIntervalSince1970) + 1)
        let tick = Timer(fireAt: next, interval: 1, target: self,
                         selector: #selector(updateClock), userInfo: nil, repeats: true)
        RunLoop.main.add(tick, forMode: .common)
        timer = tick
    }

    @objc private func updateClock() {
        panel.contentView?.needsDisplay = true
        if Date() >= Countdown.deadline { timer?.invalidate() }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) { placePanel() }

    private func placePanel() {
        guard let screen = NSScreen.screens.first else { return }
        let frame = screen.visibleFrame.insetBy(dx: 22, dy: 22)
        let x: CGFloat
        switch position {
        case .topCenter: x = (screen.frame.midX - panel.frame.width / 2).rounded()
        case .topLeft, .bottomLeft: x = frame.minX
        case .topRight, .bottomRight: x = frame.maxX - panel.frame.width
        }
        let bottom = position == .bottomLeft || position == .bottomRight
        panel.setFrameOrigin(NSPoint(x: x, y: bottom ? frame.minY : frame.maxY - panel.frame.height))
        buttonPanel.setFrameOrigin(panel.convertToScreen(face.convert(ClockFace.addButton, to: nil)).origin)
    }

    @objc private func toggleRevenue() {
        if popover.isShown {
            popover.close()
            return
        }
        let form = RevenueForm()
        form.records = (face.ledger?.records ?? []).reversed().sorted { $0.date > $1.date }
        form.onSave = { [unowned self] record in
            var ledger = try RevenueLedger()
            try ledger.save(record)
            face.ledger = ledger
        }
        form.onClose = { [weak self] in self?.popover.performClose(nil) }
        popover.contentViewController = form
        let bottom = position == .bottomLeft || position == .bottomRight
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: face.bounds, of: face, preferredEdge: bottom ? .maxY : .minY)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(withTitle: "Jan 21, 2027 · 11:59 PM Pacific", action: nil, keyEquivalent: "")
        menu.addItem(withTitle: "Add Revenue…", action: #selector(toggleRevenue), keyEquivalent: "").target = self
        menu.addItem(.separator())
        for choice in Position.allCases {
            let entry = menu.addItem(withTitle: choice.rawValue, action: #selector(movePanel(_:)), keyEquivalent: "")
            entry.target = self
            entry.state = choice == position ? .on : .off
        }
        menu.addItem(.separator())
        let login = menu.addItem(withTitle: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(withTitle: "Quit Countdown", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func movePanel(_ sender: NSMenuItem) {
        guard let choice = Position(rawValue: sender.title) else { return }
        position = choice
        placePanel()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default:
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
