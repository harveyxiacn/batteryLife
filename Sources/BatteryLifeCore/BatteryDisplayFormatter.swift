import Foundation

public enum BatteryDisplayFormatter {
    private static let percentFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0
        return formatter
    }()

    private static let decimalFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.maximumFractionDigits = 1
        formatter.minimumFractionDigits = 0
        return formatter
    }()

    private static let clockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .medium
        return formatter
    }()

    public static func percent(_ value: Double?) -> String {
        guard let value else {
            return "未知"
        }

        let rounded = max(0, min(150, value))
        return "\(percentFormatter.string(from: NSNumber(value: rounded)) ?? String(Int(rounded)))%"
    }

    public static func duration(_ minutes: Int?) -> String {
        guard let minutes else {
            return "未知"
        }

        if minutes < 60 {
            return "\(minutes) 分钟"
        }

        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        if remainingMinutes == 0 {
            return "\(hours) 小时"
        }

        return "\(hours) 小时 \(remainingMinutes) 分钟"
    }

    public static func healthGrade(_ grade: BatteryHealthGrade) -> String {
        switch grade {
        case .excellent:
            return "优秀"
        case .good:
            return "良好"
        case .fair:
            return "一般"
        case .serviceRecommended:
            return "建议检修"
        case .unknown:
            return "未知"
        }
    }

    public static func powerSource(_ kind: PowerSourceKind) -> String {
        switch kind {
        case .battery:
            return "电池供电"
        case .acPower:
            return "电源适配器"
        case .ups:
            return "UPS"
        case .unknown(let value):
            return value.isEmpty ? "未知" : value
        }
    }

    public static func timeEstimate(_ estimate: BatteryTimeEstimate) -> String {
        switch estimate.mode {
        case .remaining:
            return "剩余 \(duration(estimate.minutes))"
        case .untilFull:
            return "充满还需 \(duration(estimate.minutes))"
        case .full:
            return "已充满"
        case .unavailable:
            return "未知"
        }
    }

    public static func timeEstimateSource(_ source: BatteryTimeSource) -> String {
        switch source {
        case .system:
            return "系统估算"
        case .currentDraw:
            return "按当前放电电流估算"
        case .unlimited:
            return "已接入电源"
        case .unavailable:
            return "无可用估算"
        }
    }

    public static func capacity(_ value: Int?) -> String {
        guard let value else {
            return "未知"
        }

        return "\(value) mAh"
    }

    public static func temperature(_ value: Double?) -> String {
        guard let value else {
            return "未知"
        }

        let formatted = decimalFormatter.string(from: NSNumber(value: value)) ?? String(format: "%.1f", value)
        return "\(formatted) °C"
    }

    public static func voltage(_ value: Int?) -> String {
        guard let value else {
            return "未知"
        }

        let volts = Double(value) / 1000
        let formatted = decimalFormatter.string(from: NSNumber(value: volts)) ?? String(format: "%.1f", volts)
        return "\(formatted) V"
    }

    public static func amperage(_ value: Int?) -> String {
        guard let value else {
            return "未知"
        }

        return "\(value) mA"
    }

    public static func adapter(_ info: PowerAdapterInfo?) -> String {
        guard let info else {
            return "未连接或未知"
        }

        var parts: [String] = []
        if let watts = info.watts {
            parts.append("\(watts) W")
        }
        if let voltage = info.voltageMillivolts {
            parts.append(voltageString(voltage))
        }
        if let current = info.currentMilliamps {
            parts.append("\(current) mA")
        }

        return parts.isEmpty ? "未知" : parts.joined(separator: " · ")
    }

    public static func hardware(_ info: BatteryHardwareInfo) -> String {
        let manufacturer = normalized(info.manufacturer)
        let deviceName = normalized(info.deviceName)

        switch (manufacturer, deviceName) {
        case let (manufacturer?, deviceName?):
            return "\(manufacturer) · \(deviceName)"
        case let (manufacturer?, nil):
            return manufacturer
        case let (nil, deviceName?):
            return deviceName
        case (nil, nil):
            return "未知"
        }
    }

    public static func connection(_ info: BatteryHardwareInfo) -> String {
        let external = boolText(info.externalConnected, trueText: "外接电源已连接", falseText: "未接外接电源")
        let chargeCapable = boolText(info.externalChargeCapable, trueText: "可充电", falseText: "不可充电")
        return "\(external) · \(chargeCapable)"
    }

    public static func hardwareStatus(_ info: BatteryHardwareInfo) -> String {
        guard let status = info.permanentFailureStatus else {
            return "未知"
        }

        if status == 0 {
            return "未检测到永久故障"
        }

        return "检测到异常，代码 \(status)"
    }

    public static func maxError(_ value: Int?) -> String {
        guard let value else {
            return "未知"
        }

        return "\(value)%"
    }

    public static func packReserve(_ value: Int?) -> String {
        guard let value else {
            return "未知"
        }

        return "\(value) mAh"
    }

    public static func cellVoltages(_ values: [Int]) -> String {
        guard !values.isEmpty else {
            return "未知"
        }

        return values.map(voltageString).joined(separator: " / ")
    }

    public static func cycles(_ cycleCount: Int?, remaining: Int?, referenceLimit: Int) -> String {
        guard let cycleCount else {
            return "未知"
        }

        if let remaining {
            return "\(cycleCount) 次，参考剩余 \(remaining) / \(referenceLimit)"
        }

        return "\(cycleCount) 次"
    }

    public static func timestamp(_ date: Date) -> String {
        clockFormatter.string(from: date)
    }

    private static func voltageString(_ millivolts: Int) -> String {
        let volts = Double(millivolts) / 1000
        let formatted = decimalFormatter.string(from: NSNumber(value: volts)) ?? String(format: "%.1f", volts)
        return "\(formatted) V"
    }

    private static func normalized(_ value: String?) -> String? {
        guard let value else {
            return nil
        }

        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func boolText(_ value: Bool?, trueText: String, falseText: String) -> String {
        guard let value else {
            return "未知"
        }

        return value ? trueText : falseText
    }
}
