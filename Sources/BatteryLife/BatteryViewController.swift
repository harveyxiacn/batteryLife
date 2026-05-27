import AppKit
import BatteryLifeCore

final class BatteryViewController: NSViewController {
    private enum Layout {
        static let minWidth: CGFloat = 360
        static let maxWidth: CGFloat = 430
        static let height: CGFloat = 610
        static let horizontalPadding: CGFloat = 32
        static let headerIconSize: CGFloat = 34
        static let detailsFixedWidth: CGFloat = 112
    }

    private let viewModel: BatteryViewModel

    private let headerIconView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "BatteryLife")
    private let percentLabel = NSTextField(labelWithString: "--%")
    private let statusLabel = NSTextField(labelWithString: "正在读取")
    private let batteryLevelView = BatteryLevelView()
    private let refreshButton = NSButton(title: "刷新", target: nil, action: nil)
    private let quitButton = NSButton(title: "退出", target: nil, action: nil)

    private var rowIconViews: [Row: NSImageView] = [:]
    private var rowValueLabels: [Row: NSTextField] = [:]
    var onPreferredContentSizeChange: ((NSSize) -> Void)?

    init(viewModel: BatteryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        preferredContentSize = NSSize(width: 390, height: Layout.height)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = NSView(frame: NSRect(origin: .zero, size: preferredContentSize))
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        buildLayout()
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        viewModel.onChange = { [weak self] in
            DispatchQueue.main.async {
                self?.render()
            }
        }

        render()
    }

    private func buildLayout() {
        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 12
        root.translatesAutoresizingMaskIntoConstraints = false
        root.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)

        headerIconView.image = symbol("battery.100percent", pointSize: 25, weight: .semibold)
        headerIconView.contentTintColor = .controlAccentColor
        headerIconView.imageScaling = .scaleProportionallyUpOrDown
        headerIconView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            headerIconView.widthAnchor.constraint(equalToConstant: Layout.headerIconSize),
            headerIconView.heightAnchor.constraint(equalToConstant: Layout.headerIconSize)
        ])

        titleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        titleLabel.textColor = .secondaryLabelColor
        titleLabel.lineBreakMode = .byTruncatingTail

        percentLabel.font = .monospacedDigitSystemFont(ofSize: 38, weight: .semibold)
        percentLabel.lineBreakMode = .byTruncatingTail

        statusLabel.font = .systemFont(ofSize: 12, weight: .medium)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.lineBreakMode = .byTruncatingTail

        batteryLevelView.translatesAutoresizingMaskIntoConstraints = false
        batteryLevelView.heightAnchor.constraint(equalToConstant: 10).isActive = true

        let headerText = NSStackView()
        headerText.orientation = .vertical
        headerText.alignment = .leading
        headerText.spacing = 1
        headerText.addArrangedSubview(titleLabel)
        headerText.addArrangedSubview(percentLabel)
        headerText.addArrangedSubview(statusLabel)

        let header = NSStackView()
        header.orientation = .horizontal
        header.alignment = .centerY
        header.spacing = 10
        header.addArrangedSubview(headerIconView)
        header.addArrangedSubview(headerText)

        let details = NSGridView()
        details.translatesAutoresizingMaskIntoConstraints = false
        details.rowSpacing = 9
        details.columnSpacing = 8

        for row in Row.allCases {
            let iconView = NSImageView()
            iconView.image = symbol(row.symbolName, pointSize: 15, weight: .medium)
            iconView.contentTintColor = row.tintColor
            iconView.imageScaling = .scaleProportionallyUpOrDown
            iconView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                iconView.widthAnchor.constraint(equalToConstant: 20),
                iconView.heightAnchor.constraint(equalToConstant: 20)
            ])
            rowIconViews[row] = iconView

            let nameLabel = NSTextField(labelWithString: row.title)
            nameLabel.font = .systemFont(ofSize: 11, weight: .semibold)
            nameLabel.textColor = .secondaryLabelColor
            nameLabel.alignment = .left

            let valueLabel = NSTextField(labelWithString: "未知")
            valueLabel.font = .systemFont(ofSize: 12, weight: .regular)
            valueLabel.lineBreakMode = .byTruncatingTail
            valueLabel.maximumNumberOfLines = 2
            rowValueLabels[row] = valueLabel

            details.addRow(with: [iconView, nameLabel, valueLabel])
        }

        details.column(at: 0).xPlacement = .center
        details.column(at: 0).width = 22
        details.column(at: 1).xPlacement = .leading
        details.column(at: 1).width = 66
        details.column(at: 2).xPlacement = .leading

        let separator = NSBox()
        separator.boxType = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false

        let buttonRow = NSStackView()
        buttonRow.orientation = .horizontal
        buttonRow.alignment = .centerY
        buttonRow.spacing = 10

        refreshButton.target = self
        refreshButton.action = #selector(refreshTapped)
        refreshButton.bezelStyle = .rounded
        refreshButton.image = NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: "Refresh")
        refreshButton.imagePosition = .imageLeading
        refreshButton.font = .systemFont(ofSize: 13, weight: .medium)

        quitButton.target = self
        quitButton.action = #selector(quitTapped)
        quitButton.bezelStyle = .rounded
        quitButton.image = NSImage(systemSymbolName: "power", accessibilityDescription: "Quit")
        quitButton.imagePosition = .imageLeading
        quitButton.font = .systemFont(ofSize: 13, weight: .medium)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        buttonRow.addArrangedSubview(refreshButton)
        buttonRow.addArrangedSubview(spacer)
        buttonRow.addArrangedSubview(quitButton)

        root.addArrangedSubview(header)
        root.addArrangedSubview(batteryLevelView)
        root.addArrangedSubview(separator)
        root.addArrangedSubview(details)
        root.addArrangedSubview(buttonRow)

        view.addSubview(root)

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            root.topAnchor.constraint(equalTo: view.topAnchor),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            batteryLevelView.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -Layout.horizontalPadding),
            separator.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -Layout.horizontalPadding),
            details.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -Layout.horizontalPadding),
            buttonRow.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -Layout.horizontalPadding)
        ])
    }

    private func render() {
        guard let snapshot = viewModel.snapshot else {
            renderError(viewModel.errorMessage ?? "无法读取电池状态")
            return
        }

        titleLabel.stringValue = snapshot.name
        percentLabel.stringValue = BatteryDisplayFormatter.percent(snapshot.percentage)
        statusLabel.stringValue = "\(BatteryDisplayFormatter.powerSource(snapshot.powerSource)) · \(BatteryDisplayFormatter.timeEstimate(snapshot.timeEstimate))"
        headerIconView.image = symbol(iconName(for: snapshot), pointSize: 25, weight: .semibold)
        headerIconView.contentTintColor = accentColor(for: snapshot)
        percentLabel.textColor = accentColor(for: snapshot)

        batteryLevelView.percentage = snapshot.percentage ?? 0
        batteryLevelView.fillColor = accentColor(for: snapshot)

        rowValueLabels[.remainingTime]?.stringValue = "\(BatteryDisplayFormatter.timeEstimate(snapshot.timeEstimate)) · \(BatteryDisplayFormatter.timeEstimateSource(snapshot.timeEstimate.source))"
        rowValueLabels[.health]?.stringValue = "\(BatteryDisplayFormatter.percent(snapshot.healthPercent)) · \(BatteryDisplayFormatter.healthGrade(snapshot.healthGrade))"
        rowValueLabels[.systemHealth]?.stringValue = snapshot.systemHealthText ?? "未知"
        rowValueLabels[.cycles]?.stringValue = BatteryDisplayFormatter.cycles(
            snapshot.cycleCount,
            remaining: snapshot.remainingReferenceCycles,
            referenceLimit: snapshot.referenceCycleLimit
        )
        rowValueLabels[.capacity]?.stringValue = "\(BatteryDisplayFormatter.capacity(snapshot.maxCapacity)) / \(BatteryDisplayFormatter.capacity(snapshot.designCapacity))"
        rowValueLabels[.charging]?.stringValue = chargingText(snapshot)
        rowValueLabels[.temperature]?.stringValue = BatteryDisplayFormatter.temperature(snapshot.temperatureCelsius)
        rowValueLabels[.electrical]?.stringValue = "\(BatteryDisplayFormatter.voltage(snapshot.voltageMillivolts)) · \(BatteryDisplayFormatter.amperage(snapshot.amperageMilliamps))"
        rowValueLabels[.adapter]?.stringValue = BatteryDisplayFormatter.adapter(snapshot.adapterInfo)
        rowValueLabels[.hardware]?.stringValue = BatteryDisplayFormatter.hardware(snapshot.hardwareInfo)
        rowValueLabels[.connection]?.stringValue = BatteryDisplayFormatter.connection(snapshot.hardwareInfo)
        rowValueLabels[.hardwareStatus]?.stringValue = BatteryDisplayFormatter.hardwareStatus(snapshot.hardwareInfo)
        rowValueLabels[.cellVoltage]?.stringValue = BatteryDisplayFormatter.cellVoltages(snapshot.hardwareInfo.cellVoltageMillivolts)
        rowValueLabels[.reserve]?.stringValue = "\(BatteryDisplayFormatter.packReserve(snapshot.hardwareInfo.packReserve)) · 误差 \(BatteryDisplayFormatter.maxError(snapshot.hardwareInfo.maxErrorPercent))"
        rowValueLabels[.updatedAt]?.stringValue = BatteryDisplayFormatter.timestamp(snapshot.capturedAt)
        updatePreferredContentSize()
    }

    private func renderError(_ message: String) {
        titleLabel.stringValue = "BatteryLife"
        percentLabel.stringValue = "--%"
        statusLabel.stringValue = message
        headerIconView.image = symbol("exclamationmark.triangle", pointSize: 25, weight: .semibold)
        headerIconView.contentTintColor = .systemOrange
        percentLabel.textColor = .labelColor
        batteryLevelView.percentage = 0
        batteryLevelView.fillColor = .systemOrange

        for row in Row.allCases {
            rowValueLabels[row]?.stringValue = "未知"
        }

        rowValueLabels[.remainingTime]?.stringValue = message
        updatePreferredContentSize()
    }

    private func updatePreferredContentSize() {
        let headerTextWidth = [
            measuredWidth(titleLabel.stringValue, font: titleLabel.font),
            measuredWidth(percentLabel.stringValue, font: percentLabel.font),
            measuredWidth(statusLabel.stringValue, font: statusLabel.font)
        ].max() ?? 0

        let valueWidth = rowValueLabels.values
            .map { measuredWidth($0.stringValue, font: $0.font) }
            .max() ?? 0

        let headerWidth = Layout.headerIconSize + 10 + headerTextWidth + Layout.horizontalPadding
        let detailsWidth = Layout.detailsFixedWidth + min(valueWidth, 270) + Layout.horizontalPadding
        let targetWidth = min(Layout.maxWidth, max(Layout.minWidth, max(headerWidth, detailsWidth))).rounded(.up)
        let nextSize = NSSize(width: targetWidth, height: Layout.height)

        guard nextSize != preferredContentSize else {
            return
        }

        preferredContentSize = nextSize
        view.setFrameSize(nextSize)
        onPreferredContentSizeChange?(nextSize)
    }

    private func measuredWidth(_ text: String, font: NSFont?) -> CGFloat {
        let font = font ?? .systemFont(ofSize: 12)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }

    private func iconName(for snapshot: BatterySnapshot) -> String {
        if snapshot.isCharging {
            return "battery.100percent.bolt"
        }

        guard let percentage = snapshot.percentage else {
            return "battery.0percent"
        }

        switch percentage {
        case 75...:
            return "battery.100percent"
        case 50..<75:
            return "battery.75percent"
        case 25..<50:
            return "battery.50percent"
        case 10..<25:
            return "battery.25percent"
        default:
            return "battery.0percent"
        }
    }

    private func accentColor(for snapshot: BatterySnapshot) -> NSColor {
        if snapshot.isCharging {
            return .systemGreen
        }

        guard let percentage = snapshot.percentage else {
            return .controlAccentColor
        }

        switch percentage {
        case 50...:
            return .controlAccentColor
        case 20..<50:
            return .systemOrange
        default:
            return .systemRed
        }
    }

    private func symbol(_ name: String, pointSize: CGFloat, weight: NSFont.Weight) -> NSImage? {
        let configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)
        image?.isTemplate = true
        return image?.withSymbolConfiguration(configuration) ?? image
    }

    private func chargingText(_ snapshot: BatterySnapshot) -> String {
        if snapshot.isCharged == true {
            return "已充满"
        }

        if snapshot.isCharging {
            return "正在充电"
        }

        return BatteryDisplayFormatter.powerSource(snapshot.powerSource)
    }

    @objc private func refreshTapped() {
        viewModel.refresh()
    }

    @objc private func quitTapped() {
        NSApplication.shared.terminate(nil)
    }
}

private enum Row: CaseIterable {
    case remainingTime
    case health
    case systemHealth
    case cycles
    case capacity
    case charging
    case temperature
    case electrical
    case adapter
    case hardware
    case connection
    case hardwareStatus
    case cellVoltage
    case reserve
    case updatedAt

    var title: String {
        switch self {
        case .remainingTime:
            return "剩余时间"
        case .health:
            return "健康度"
        case .systemHealth:
            return "系统状态"
        case .cycles:
            return "循环次数"
        case .capacity:
            return "容量"
        case .charging:
            return "供电"
        case .temperature:
            return "温度"
        case .electrical:
            return "电压/电流"
        case .adapter:
            return "适配器"
        case .hardware:
            return "电池信息"
        case .connection:
            return "连接能力"
        case .hardwareStatus:
            return "硬件状态"
        case .cellVoltage:
            return "电芯电压"
        case .reserve:
            return "保留/误差"
        case .updatedAt:
            return "更新时间"
        }
    }

    var symbolName: String {
        switch self {
        case .remainingTime:
            return "clock"
        case .health:
            return "heart.text.square"
        case .systemHealth:
            return "checkmark.seal"
        case .cycles:
            return "repeat"
        case .capacity:
            return "rectangle.stack"
        case .charging:
            return "bolt"
        case .temperature:
            return "thermometer.medium"
        case .electrical:
            return "waveform.path.ecg"
        case .adapter:
            return "powerplug"
        case .hardware:
            return "cpu"
        case .connection:
            return "cable.connector"
        case .hardwareStatus:
            return "stethoscope"
        case .cellVoltage:
            return "point.3.connected.trianglepath.dotted"
        case .reserve:
            return "gauge.with.dots.needle.33percent"
        case .updatedAt:
            return "calendar.badge.clock"
        }
    }

    var tintColor: NSColor {
        switch self {
        case .remainingTime:
            return .systemBlue
        case .health, .systemHealth:
            return .systemGreen
        case .cycles:
            return .systemPurple
        case .capacity:
            return .systemTeal
        case .charging, .electrical:
            return .systemYellow
        case .adapter, .connection:
            return .systemBlue
        case .hardware:
            return .systemGray
        case .hardwareStatus:
            return .systemGreen
        case .cellVoltage:
            return .systemIndigo
        case .reserve:
            return .systemPink
        case .temperature:
            return .systemOrange
        case .updatedAt:
            return .secondaryLabelColor
        }
    }
}
