import Foundation
import IOKit
import IOKit.ps

public final class IOKitBatteryProvider: BatteryProviding {
    public init() {}

    public func snapshot() throws -> BatterySnapshot {
        let powerSource = try readInternalBatteryPowerSource()
        let registry = readBatteryRegistry()

        let currentCapacity = registry.int("AppleRawCurrentCapacity") ?? powerSource.currentCapacity
        let maxCapacity = registry.int("AppleRawMaxCapacity") ?? registry.int("MaxCapacity") ?? powerSource.maxCapacity
        let designCapacity = registry.int("DesignCapacity")
        let cycleCount = registry.int("CycleCount")
        let designCycleCount = reasonableDesignCycleCount(from: registry)
        let referenceLimit = designCycleCount ?? BatteryMetrics.defaultReferenceCycleLimit
        let healthPercent = BatteryMetrics.healthPercent(maxCapacity: maxCapacity, designCapacity: designCapacity)
        let healthGrade = BatteryMetrics.healthGrade(for: healthPercent)
        let remainingCycles = BatteryMetrics.remainingReferenceCycles(
            cycleCount: cycleCount,
            referenceLimit: referenceLimit
        )
        let systemTimeToEmpty = BatteryMetrics.normalizedSystemMinutes(powerSource.timeToEmptyMinutes)
        let systemTimeToFullCharge = BatteryMetrics.normalizedSystemMinutes(powerSource.timeToFullChargeMinutes)
        let amperage = registry.int("Amperage")
        let timeEstimate = BatteryMetrics.estimateTime(
            powerSource: powerSource.powerSource,
            isCharging: powerSource.isCharging,
            isCharged: powerSource.isCharged,
            systemTimeToEmptyMinutes: systemTimeToEmpty,
            systemTimeToFullChargeMinutes: systemTimeToFullCharge,
            currentCapacity: currentCapacity,
            amperageMilliamps: amperage
        )
        let adapterInfo = powerAdapterInfo(from: registry)
        let batteryData = registry.dictionary("BatteryData")
        let hardwareInfo = BatteryHardwareInfo(
            manufacturer: registry.string("Manufacturer"),
            deviceName: registry.string("DeviceName"),
            batteryInstalled: registry.bool("BatteryInstalled"),
            externalConnected: registry.bool("ExternalConnected"),
            externalChargeCapable: registry.bool("ExternalChargeCapable"),
            permanentFailureStatus: registry.int("PermanentFailureStatus"),
            maxErrorPercent: registry.int("MaxErr"),
            packReserve: registry.int("PackReserve"),
            cellVoltageMillivolts: batteryData?.intArray("CellVoltage") ?? []
        )

        return BatterySnapshot(
            name: powerSource.name,
            percentage: BatteryMetrics.percentage(currentCapacity: powerSource.currentCapacity, maxCapacity: powerSource.maxCapacity),
            currentCapacity: currentCapacity,
            maxCapacity: maxCapacity,
            designCapacity: designCapacity,
            cycleCount: cycleCount,
            designCycleCount: designCycleCount,
            referenceCycleLimit: referenceLimit,
            remainingReferenceCycles: remainingCycles,
            healthPercent: healthPercent,
            healthGrade: healthGrade,
            systemHealthText: powerSource.healthText,
            powerSource: powerSource.powerSource,
            isCharging: powerSource.isCharging,
            isCharged: powerSource.isCharged,
            timeEstimate: timeEstimate,
            systemTimeToEmptyMinutes: systemTimeToEmpty,
            systemTimeToFullChargeMinutes: systemTimeToFullCharge,
            temperatureCelsius: BatteryMetrics.celsiusFromBatteryTemperature(registry.int("Temperature")),
            voltageMillivolts: registry.int("Voltage"),
            amperageMilliamps: amperage,
            adapterInfo: adapterInfo,
            hardwareInfo: hardwareInfo,
            capturedAt: Date()
        )
    }

    private func readInternalBatteryPowerSource() throws -> PowerSourceDescription {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            throw BatteryProviderError.powerSourceUnavailable
        }

        guard let sourceList = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else {
            throw BatteryProviderError.powerSourceUnavailable
        }

        for source in sourceList {
            guard
                let unmanagedDescription = IOPSGetPowerSourceDescription(info, source),
                let description = unmanagedDescription.takeUnretainedValue() as? [String: Any]
            else {
                continue
            }

            let type = description.string(PowerSourceKeys.type) ?? ""
            if type == PowerSourceKeys.internalBatteryType {
                return PowerSourceDescription(dictionary: description)
            }
        }

        throw BatteryProviderError.noBatteryFound
    }

    private func readBatteryRegistry() -> [String: Any] {
        guard let matching = IOServiceMatching("AppleSmartBattery") else {
            return [:]
        }

        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        guard result == KERN_SUCCESS else {
            return [:]
        }

        defer { IOObjectRelease(iterator) }

        let service = IOIteratorNext(iterator)
        guard service != 0 else {
            return [:]
        }

        defer { IOObjectRelease(service) }

        var properties: Unmanaged<CFMutableDictionary>?
        let propertyResult = IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0)
        guard
            propertyResult == KERN_SUCCESS,
            let dictionary = properties?.takeRetainedValue() as? [String: Any]
        else {
            return [:]
        }

        return dictionary
    }

    private func reasonableDesignCycleCount(from registry: [String: Any]) -> Int? {
        let candidates = [
            registry.int("DesignCycleCount9C"),
            registry.int("DesignCycleCount"),
            registry.int("DesignCycleCount70")
        ]

        let validCounts: [Int] = candidates.compactMap { candidate -> Int? in
            guard let value = candidate, value > 0, value < 10_000 else {
                return nil
            }

            return value
        }

        return validCounts.first
    }

    private func powerAdapterInfo(from registry: [String: Any]) -> PowerAdapterInfo? {
        let adapterDetails = registry.dictionary("AdapterDetails")
            ?? registry.dictionaryArray("AppleRawAdapterDetails").first

        guard let adapterDetails else {
            return nil
        }

        return PowerAdapterInfo(
            watts: adapterDetails.int("Watts"),
            voltageMillivolts: adapterDetails.int("AdapterVoltage"),
            currentMilliamps: adapterDetails.int("Current"),
            familyCode: adapterDetails.int("FamilyCode"),
            source: adapterDetails.int("Source")
        )
    }
}

private struct PowerSourceDescription {
    let name: String
    let currentCapacity: Int?
    let maxCapacity: Int?
    let isCharging: Bool
    let isCharged: Bool?
    let powerSource: PowerSourceKind
    let timeToEmptyMinutes: Int?
    let timeToFullChargeMinutes: Int?
    let healthText: String?

    init(dictionary: [String: Any]) {
        name = dictionary.string(PowerSourceKeys.name) ?? "Internal Battery"
        currentCapacity = dictionary.int(PowerSourceKeys.currentCapacity)
        maxCapacity = dictionary.int(PowerSourceKeys.maxCapacity)
        isCharging = dictionary.bool(PowerSourceKeys.isCharging) ?? false
        isCharged = dictionary.bool(PowerSourceKeys.isCharged)
        powerSource = PowerSourceKind(rawPowerSource: dictionary.string(PowerSourceKeys.powerSourceState))
        timeToEmptyMinutes = dictionary.int(PowerSourceKeys.timeToEmpty)
        timeToFullChargeMinutes = dictionary.int(PowerSourceKeys.timeToFullCharge)
        healthText = dictionary.string(PowerSourceKeys.batteryHealth)
    }
}

private enum PowerSourceKeys {
    static let type = kIOPSTypeKey as String
    static let name = kIOPSNameKey as String
    static let currentCapacity = kIOPSCurrentCapacityKey as String
    static let maxCapacity = kIOPSMaxCapacityKey as String
    static let isCharging = kIOPSIsChargingKey as String
    static let isCharged = kIOPSIsChargedKey as String
    static let powerSourceState = kIOPSPowerSourceStateKey as String
    static let timeToEmpty = kIOPSTimeToEmptyKey as String
    static let timeToFullCharge = kIOPSTimeToFullChargeKey as String
    static let batteryHealth = kIOPSBatteryHealthKey as String
    static let internalBatteryType = kIOPSInternalBatteryType as String
    static let acPowerValue = kIOPSACPowerValue as String
    static let batteryPowerValue = kIOPSBatteryPowerValue as String
    static let upsPowerValue = "UPS Power"
}

private extension PowerSourceKind {
    init(rawPowerSource: String?) {
        switch rawPowerSource {
        case PowerSourceKeys.batteryPowerValue:
            self = .battery
        case PowerSourceKeys.acPowerValue:
            self = .acPower
        case PowerSourceKeys.upsPowerValue:
            self = .ups
        case .some(let value):
            self = .unknown(value)
        case .none:
            self = .unknown("")
        }
    }
}

private extension Dictionary where Key == String, Value == Any {
    func int(_ key: String) -> Int? {
        if let value = self[key] as? Int {
            return value
        }

        if let value = self[key] as? Double {
            return Int(value)
        }

        if let value = self[key] as? NSNumber {
            return value.intValue
        }

        if let value = self[key] as? String {
            return Int(value)
        }

        return nil
    }

    func bool(_ key: String) -> Bool? {
        if let value = self[key] as? Bool {
            return value
        }

        if let value = self[key] as? NSNumber {
            return value.boolValue
        }

        if let value = self[key] as? String {
            switch value.lowercased() {
            case "true", "yes", "1":
                return true
            case "false", "no", "0":
                return false
            default:
                return nil
            }
        }

        return nil
    }

    func string(_ key: String) -> String? {
        if let value = self[key] as? String {
            return value
        }

        if let value = self[key] as? CustomStringConvertible {
            return value.description
        }

        return nil
    }

    func dictionary(_ key: String) -> [String: Any]? {
        if let value = self[key] as? [String: Any] {
            return value
        }

        if let value = self[key] as? NSDictionary {
            return value as? [String: Any]
        }

        return nil
    }

    func dictionaryArray(_ key: String) -> [[String: Any]] {
        if let value = self[key] as? [[String: Any]] {
            return value
        }

        if let value = self[key] as? NSArray {
            return value.compactMap { item in
                if let dictionary = item as? [String: Any] {
                    return dictionary
                }

                if let dictionary = item as? NSDictionary {
                    return dictionary as? [String: Any]
                }

                return nil
            }
        }

        return []
    }

    func intArray(_ key: String) -> [Int] {
        if let value = self[key] as? [Int] {
            return value
        }

        if let value = self[key] as? [NSNumber] {
            return value.map(\.intValue)
        }

        if let value = self[key] as? NSArray {
            return value.compactMap { item in
                if let number = item as? NSNumber {
                    return number.intValue
                }

                if let int = item as? Int {
                    return int
                }

                if let string = item as? String {
                    return Int(string)
                }

                return nil
            }
        }

        return []
    }
}
