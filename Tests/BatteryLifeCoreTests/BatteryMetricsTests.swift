import Testing
@testable import BatteryLifeCore

@Test func percentageUsesCurrentAndMaxCapacity() {
    #expect(BatteryMetrics.percentage(currentCapacity: 2500, maxCapacity: 5000) == 50)
    #expect(BatteryMetrics.percentage(currentCapacity: 2500, maxCapacity: 0) == nil)
}

@Test func healthPercentUsesMaxAndDesignCapacity() {
    #expect(BatteryMetrics.healthPercent(maxCapacity: 4800, designCapacity: 6000) == 80)
    #expect(BatteryMetrics.healthPercent(maxCapacity: nil, designCapacity: 6000) == nil)
}

@Test func healthGradeBoundaries() {
    #expect(BatteryMetrics.healthGrade(for: 95) == .excellent)
    #expect(BatteryMetrics.healthGrade(for: 85) == .good)
    #expect(BatteryMetrics.healthGrade(for: 75) == .fair)
    #expect(BatteryMetrics.healthGrade(for: 65) == .serviceRecommended)
    #expect(BatteryMetrics.healthGrade(for: nil) == .unknown)
}

@Test func remainingReferenceCyclesClampAtZero() {
    #expect(BatteryMetrics.remainingReferenceCycles(cycleCount: 120, referenceLimit: 1000) == 880)
    #expect(BatteryMetrics.remainingReferenceCycles(cycleCount: 1200, referenceLimit: 1000) == 0)
    #expect(BatteryMetrics.remainingReferenceCycles(cycleCount: nil, referenceLimit: 1000) == nil)
}

@Test func usesSystemDischargeEstimateFirst() {
    let estimate = BatteryMetrics.estimateTime(
        powerSource: .battery,
        isCharging: false,
        isCharged: false,
        systemTimeToEmptyMinutes: 312,
        systemTimeToFullChargeMinutes: nil,
        currentCapacity: 4000,
        amperageMilliamps: -1000
    )

    #expect(estimate == BatteryTimeEstimate(minutes: 312, mode: .remaining, source: .system))
}

@Test func fallsBackToCurrentDrawForDischargeEstimate() {
    let estimate = BatteryMetrics.estimateTime(
        powerSource: .battery,
        isCharging: false,
        isCharged: false,
        systemTimeToEmptyMinutes: nil,
        systemTimeToFullChargeMinutes: nil,
        currentCapacity: 4000,
        amperageMilliamps: -1000
    )

    #expect(estimate == BatteryTimeEstimate(minutes: 240, mode: .remaining, source: .currentDraw))
}

@Test func usesChargeEstimateWhenCharging() {
    let estimate = BatteryMetrics.estimateTime(
        powerSource: .acPower,
        isCharging: true,
        isCharged: false,
        systemTimeToEmptyMinutes: nil,
        systemTimeToFullChargeMinutes: 95,
        currentCapacity: 4000,
        amperageMilliamps: 1200
    )

    #expect(estimate == BatteryTimeEstimate(minutes: 95, mode: .untilFull, source: .system))
}

@Test func temperatureConversion() {
    let celsiusValue = BatteryMetrics.celsiusFromBatteryTemperature(3115) ?? 0
    let kelvinValue = BatteryMetrics.celsiusFromBatteryTemperature(30315) ?? 0

    #expect(abs(celsiusValue - 31.15) < 0.01)
    #expect(abs(kelvinValue - 30) < 0.01)
}
