import Foundation

public enum BatteryMetrics {
    public static let defaultReferenceCycleLimit = 1000
    private static let unknownTime = -1
    private static let unlimitedTime = -2

    public static func percentage(currentCapacity: Int?, maxCapacity: Int?) -> Double? {
        guard
            let currentCapacity,
            let maxCapacity,
            maxCapacity > 0
        else {
            return nil
        }

        return min(100, max(0, (Double(currentCapacity) / Double(maxCapacity)) * 100))
    }

    public static func healthPercent(maxCapacity: Int?, designCapacity: Int?) -> Double? {
        guard
            let maxCapacity,
            let designCapacity,
            maxCapacity > 0,
            designCapacity > 0
        else {
            return nil
        }

        return min(150, max(0, (Double(maxCapacity) / Double(designCapacity)) * 100))
    }

    public static func healthGrade(for healthPercent: Double?) -> BatteryHealthGrade {
        guard let healthPercent else {
            return .unknown
        }

        switch healthPercent {
        case 90...:
            return .excellent
        case 80..<90:
            return .good
        case 70..<80:
            return .fair
        default:
            return .serviceRecommended
        }
    }

    public static func remainingReferenceCycles(
        cycleCount: Int?,
        referenceLimit: Int = defaultReferenceCycleLimit
    ) -> Int? {
        guard let cycleCount, referenceLimit > 0 else {
            return nil
        }

        return max(0, referenceLimit - max(0, cycleCount))
    }

    public static func normalizedSystemMinutes(_ minutes: Int?) -> Int? {
        guard let minutes, minutes >= 0 else {
            return nil
        }

        return minutes
    }

    public static func isUnlimitedSystemTime(_ minutes: Int?) -> Bool {
        minutes == unlimitedTime
    }

    public static func estimateTime(
        powerSource: PowerSourceKind,
        isCharging: Bool,
        isCharged: Bool?,
        systemTimeToEmptyMinutes: Int?,
        systemTimeToFullChargeMinutes: Int?,
        currentCapacity: Int?,
        amperageMilliamps: Int?
    ) -> BatteryTimeEstimate {
        if isCharged == true {
            return BatteryTimeEstimate(minutes: nil, mode: .full, source: .unlimited)
        }

        if isCharging {
            if let minutes = normalizedSystemMinutes(systemTimeToFullChargeMinutes) {
                return BatteryTimeEstimate(minutes: minutes, mode: .untilFull, source: .system)
            }

            return BatteryTimeEstimate(minutes: nil, mode: .untilFull, source: .unavailable)
        }

        if case .battery = powerSource {
            if let minutes = normalizedSystemMinutes(systemTimeToEmptyMinutes) {
                return BatteryTimeEstimate(minutes: minutes, mode: .remaining, source: .system)
            }

            if
                let currentCapacity,
                currentCapacity > 0,
                let amperageMilliamps,
                amperageMilliamps < 0
            {
                let estimate = Int((Double(currentCapacity) / Double(abs(amperageMilliamps))) * 60)
                if estimate > 0 {
                    return BatteryTimeEstimate(minutes: estimate, mode: .remaining, source: .currentDraw)
                }
            }

            return BatteryTimeEstimate(minutes: nil, mode: .remaining, source: .unavailable)
        }

        return BatteryTimeEstimate(minutes: nil, mode: .unavailable, source: .unavailable)
    }

    public static func celsiusFromBatteryTemperature(_ rawTemperature: Int?) -> Double? {
        guard let rawTemperature, rawTemperature > 0 else {
            return nil
        }

        if rawTemperature > 20_000 {
            return (Double(rawTemperature) / 100) - 273.15
        }

        return Double(rawTemperature) / 100
    }
}
