# BatteryLife 技术设计

## 技术选型

- 语言：Swift 6。
- 构建：Swift Package Manager。
- UI：AppKit 菜单栏应用。
- 电池数据：IOKit `IOPowerSources` 和 `AppleSmartBattery` IORegistry。
- 测试：Swift Testing / XCTest 兼容的 SwiftPM 测试目标。

选择 AppKit 而不是完整 Xcode/SwiftUI 工程，是为了让项目在只有 Apple Command Line Tools 的机器上也能完成构建、测试和运行。

## 架构

```text
BatteryLife
├── BatteryLifeCore
│   ├── BatterySnapshot          电池状态数据模型
│   ├── BatteryMetrics           健康度、循环、时间估算逻辑
│   ├── BatteryDisplayFormatter  展示格式化
│   └── IOKitBatteryProvider     IOKit 数据采集
└── BatteryLife
    ├── AppDelegate              菜单栏生命周期、定时刷新
    ├── BatteryViewModel         UI 状态和刷新入口
    ├── BatteryViewController    AppKit 详情界面
    └── main                     NSApplication 入口
```

## 数据流

1. `AppDelegate` 启动 `BatteryViewModel` 并创建 `NSStatusItem`。
2. `BatteryViewModel.refresh()` 调用 `IOKitBatteryProvider.snapshot()`。
3. `IOKitBatteryProvider` 从 `IOPowerSources` 获取电量、充电状态和系统剩余时间。
4. 同一 provider 从 IORegistry 的 `AppleSmartBattery` 节点读取设计容量、满充容量、循环次数、温度、电压、电流、适配器、电芯和硬件状态。
5. `BatteryMetrics` 计算健康度、剩余循环次数和 fallback 时间估算。
6. `BatteryViewController` 根据 snapshot 更新界面。

## 时间估算策略

- 放电时优先使用系统 `Time to Empty`。
- 充电时优先使用系统 `Time to Full Charge`。
- 如果系统没有给出放电剩余时间，并且存在当前容量和负电流，则使用：

```text
remaining minutes = current capacity mAh / abs(amperage mA) * 60
```

这个 fallback 只反映当前负载下的瞬时估算，负载变化会导致结果变化。

## 健康度策略

```text
health percent = MaxCapacity / DesignCapacity * 100
```

状态分级：

- 90% 及以上：优秀
- 80% 到 90%：良好
- 70% 到 80%：一般
- 70% 以下：建议检修

如果系统直接返回了电池健康文本，则 UI 同时展示系统状态。

## 权限和隐私

IOKit 电池读取不需要额外用户授权。应用不使用网络，不写入个人数据，不持久化电池信息。注册表中可能包含电池或适配器序列号，应用会跳过这些字段，不在 UI 中显示。

## 已知限制

- 无内置电池的 Mac mini、Mac Studio、Mac Pro 会显示无电池状态。
- Apple 不保证所有机型都暴露相同的 IORegistry 键，缺失字段会显示为未知。
- 循环剩余量是参考值，不等同于官方维修或保修判断。
