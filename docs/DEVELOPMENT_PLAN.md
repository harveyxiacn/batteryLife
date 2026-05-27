# BatteryLife 开发计划

## 阶段 1：需求和设计

- 明确菜单栏工具定位。
- 定义电池状态、健康度、时间估算、循环寿命等核心指标。
- 选择 SwiftPM + AppKit + IOKit 的技术路径。

## 阶段 2：核心模块

- 建立 `BatterySnapshot` 数据模型。
- 实现健康度、循环次数和时间估算逻辑。
- 实现 IOKit 数据采集。
- 增加核心计算测试。

## 阶段 3：macOS 应用

- 实现 `NSStatusItem` 菜单栏入口。
- 实现详情 popover。
- 实现自动刷新和手动刷新。
- 实现错误状态展示。

## 阶段 4：交付

- 增加 README 和构建说明。
- 增加 `.app` 打包脚本。
- 运行 `swift build` 和 `swift test`。
- 修复构建和测试中发现的问题。
