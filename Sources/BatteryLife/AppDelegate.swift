import AppKit
import BatteryLifeCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let viewModel = BatteryViewModel(provider: IOKitBatteryProvider())
    private var refreshTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureStatusItem()
        configurePopover()
        refresh()

        refreshTimer = Timer.scheduledTimer(
            timeInterval: 60,
            target: self,
            selector: #selector(refreshTimerFired),
            userInfo: nil,
            repeats: true
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        refreshTimer?.invalidate()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else {
            return
        }

        button.target = self
        button.action = #selector(togglePopover)
        button.imagePosition = .imageLeading
        button.image = NSImage(systemSymbolName: "battery.100percent", accessibilityDescription: "Battery")
        button.image?.isTemplate = true
        button.title = "--%"
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.delegate = self

        let controller = BatteryViewController(viewModel: viewModel)
        controller.onPreferredContentSizeChange = { [weak self] size in
            self?.popover.contentSize = size
        }
        popover.contentViewController = controller
        popover.contentSize = controller.preferredContentSize
    }

    private func refresh() {
        viewModel.refresh()
        updateStatusItem()
    }

    private func updateStatusItem() {
        guard let button = statusItem.button else {
            return
        }

        if let snapshot = viewModel.snapshot {
            button.title = BatteryDisplayFormatter.percent(snapshot.percentage)
            button.toolTip = "\(snapshot.name) · \(BatteryDisplayFormatter.timeEstimate(snapshot.timeEstimate))"
            button.image = image(for: snapshot.percentage, isCharging: snapshot.isCharging)
            button.image?.isTemplate = true
        } else {
            button.title = "--%"
            button.toolTip = viewModel.errorMessage ?? "无法读取电池状态"
            button.image = NSImage(systemSymbolName: "battery.0percent", accessibilityDescription: "Battery unavailable")
            button.image?.isTemplate = true
        }
    }

    private func image(for percentage: Double?, isCharging: Bool) -> NSImage? {
        if isCharging {
            return NSImage(systemSymbolName: "battery.100percent.bolt", accessibilityDescription: "Charging")
        }

        guard let percentage else {
            return NSImage(systemSymbolName: "battery.0percent", accessibilityDescription: "Battery")
        }

        switch percentage {
        case 75...:
            return NSImage(systemSymbolName: "battery.100percent", accessibilityDescription: "Battery high")
        case 50..<75:
            return NSImage(systemSymbolName: "battery.75percent", accessibilityDescription: "Battery medium high")
        case 25..<50:
            return NSImage(systemSymbolName: "battery.50percent", accessibilityDescription: "Battery medium")
        case 10..<25:
            return NSImage(systemSymbolName: "battery.25percent", accessibilityDescription: "Battery low")
        default:
            return NSImage(systemSymbolName: "battery.0percent", accessibilityDescription: "Battery critical")
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else {
            return
        }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            refresh()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
    }

    @objc private func refreshTimerFired(_ timer: Timer) {
        refresh()
    }
}
