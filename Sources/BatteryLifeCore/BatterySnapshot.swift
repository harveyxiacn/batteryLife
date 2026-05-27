import Foundation

public enum PowerSourceKind: Equatable {
    case battery
    case acPower
    case ups
    case unknown(String)
}

public enum BatteryTimeMode: Equatable {
    case remaining
    case untilFull
    case full
    case unavailable
}

public enum BatteryTimeSource: Equatable {
    case system
    case currentDraw
    case unlimited
    case unavailable
}

public struct BatteryTimeEstimate: Equatable {
    public let minutes: Int?
    public let mode: BatteryTimeMode
    public let source: BatteryTimeSource

    public init(minutes: Int?, mode: BatteryTimeMode, source: BatteryTimeSource) {
        self.minutes = minutes
        self.mode = mode
        self.source = source
    }
}

public struct PowerAdapterInfo: Equatable {
    public let watts: Int?
    public let voltageMillivolts: Int?
    public let currentMilliamps: Int?
    public let familyCode: Int?
    public let source: Int?

    public init(
        watts: Int?,
        voltageMillivolts: Int?,
        currentMilliamps: Int?,
        familyCode: Int?,
        source: Int?
    ) {
        self.watts = watts
        self.voltageMillivolts = voltageMillivolts
        self.currentMilliamps = currentMilliamps
        self.familyCode = familyCode
        self.source = source
    }
}

public struct BatteryHardwareInfo: Equatable {
    public let manufacturer: String?
    public let deviceName: String?
    public let batteryInstalled: Bool?
    public let externalConnected: Bool?
    public let externalChargeCapable: Bool?
    public let permanentFailureStatus: Int?
    public let maxErrorPercent: Int?
    public let packReserve: Int?
    public let cellVoltageMillivolts: [Int]

    public init(
        manufacturer: String?,
        deviceName: String?,
        batteryInstalled: Bool?,
        externalConnected: Bool?,
        externalChargeCapable: Bool?,
        permanentFailureStatus: Int?,
        maxErrorPercent: Int?,
        packReserve: Int?,
        cellVoltageMillivolts: [Int]
    ) {
        self.manufacturer = manufacturer
        self.deviceName = deviceName
        self.batteryInstalled = batteryInstalled
        self.externalConnected = externalConnected
        self.externalChargeCapable = externalChargeCapable
        self.permanentFailureStatus = permanentFailureStatus
        self.maxErrorPercent = maxErrorPercent
        self.packReserve = packReserve
        self.cellVoltageMillivolts = cellVoltageMillivolts
    }
}

public enum BatteryHealthGrade: Equatable {
    case excellent
    case good
    case fair
    case serviceRecommended
    case unknown
}

public struct BatterySnapshot: Equatable {
    public let name: String
    public let percentage: Double?
    public let currentCapacity: Int?
    public let maxCapacity: Int?
    public let designCapacity: Int?
    public let cycleCount: Int?
    public let designCycleCount: Int?
    public let referenceCycleLimit: Int
    public let remainingReferenceCycles: Int?
    public let healthPercent: Double?
    public let healthGrade: BatteryHealthGrade
    public let systemHealthText: String?
    public let powerSource: PowerSourceKind
    public let isCharging: Bool
    public let isCharged: Bool?
    public let timeEstimate: BatteryTimeEstimate
    public let systemTimeToEmptyMinutes: Int?
    public let systemTimeToFullChargeMinutes: Int?
    public let temperatureCelsius: Double?
    public let voltageMillivolts: Int?
    public let amperageMilliamps: Int?
    public let adapterInfo: PowerAdapterInfo?
    public let hardwareInfo: BatteryHardwareInfo
    public let capturedAt: Date

    public init(
        name: String,
        percentage: Double?,
        currentCapacity: Int?,
        maxCapacity: Int?,
        designCapacity: Int?,
        cycleCount: Int?,
        designCycleCount: Int?,
        referenceCycleLimit: Int,
        remainingReferenceCycles: Int?,
        healthPercent: Double?,
        healthGrade: BatteryHealthGrade,
        systemHealthText: String?,
        powerSource: PowerSourceKind,
        isCharging: Bool,
        isCharged: Bool?,
        timeEstimate: BatteryTimeEstimate,
        systemTimeToEmptyMinutes: Int?,
        systemTimeToFullChargeMinutes: Int?,
        temperatureCelsius: Double?,
        voltageMillivolts: Int?,
        amperageMilliamps: Int?,
        adapterInfo: PowerAdapterInfo?,
        hardwareInfo: BatteryHardwareInfo,
        capturedAt: Date
    ) {
        self.name = name
        self.percentage = percentage
        self.currentCapacity = currentCapacity
        self.maxCapacity = maxCapacity
        self.designCapacity = designCapacity
        self.cycleCount = cycleCount
        self.designCycleCount = designCycleCount
        self.referenceCycleLimit = referenceCycleLimit
        self.remainingReferenceCycles = remainingReferenceCycles
        self.healthPercent = healthPercent
        self.healthGrade = healthGrade
        self.systemHealthText = systemHealthText
        self.powerSource = powerSource
        self.isCharging = isCharging
        self.isCharged = isCharged
        self.timeEstimate = timeEstimate
        self.systemTimeToEmptyMinutes = systemTimeToEmptyMinutes
        self.systemTimeToFullChargeMinutes = systemTimeToFullChargeMinutes
        self.temperatureCelsius = temperatureCelsius
        self.voltageMillivolts = voltageMillivolts
        self.amperageMilliamps = amperageMilliamps
        self.adapterInfo = adapterInfo
        self.hardwareInfo = hardwareInfo
        self.capturedAt = capturedAt
    }
}

public enum BatteryProviderError: LocalizedError, Equatable {
    case powerSourceUnavailable
    case noBatteryFound
    case registryUnavailable

    public var errorDescription: String? {
        switch self {
        case .powerSourceUnavailable:
            return "无法读取 macOS 电源信息。"
        case .noBatteryFound:
            return "没有检测到内置电池。"
        case .registryUnavailable:
            return "无法读取电池硬件注册表信息。"
        }
    }
}

public protocol BatteryProviding {
    func snapshot() throws -> BatterySnapshot
}
