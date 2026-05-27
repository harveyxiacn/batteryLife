# BatteryLife

BatteryLife 是一个原生 macOS 菜单栏应用，用于查看 Mac 电池的剩余电量、估计剩余使用时间、电池健康度、循环次数、温度、电压和电流等信息。

## 功能

- 菜单栏常驻显示当前电量百分比。
- 点击菜单栏图标查看电池详情。
- 显示系统估算的剩余使用时间或充满所需时间。
- 显示基于设计容量和满充容量计算的健康度。
- 显示循环次数和 1000 次参考循环预算的剩余量。
- 显示温度、电压、电流和最近刷新时间。
- 显示电源适配器功率、电芯电压、电池厂商/型号、硬件故障标记和容量估算误差。
- 支持手动刷新和 60 秒自动刷新。

## 运行

开发运行：

```bash
swift run BatteryLife
```

构建验证：

```bash
swift build
swift test
```

打包为 `.app`：

```bash
./scripts/build_app.sh
open .build/release/BatteryLife.app
```

当前环境只需要 Apple Command Line Tools；不依赖完整 Xcode 工程。

## 数据说明

BatteryLife 使用 macOS 的 IOKit 电源 API 读取数据。剩余使用时间优先采用系统估算值；当系统没有给出剩余时间且设备正在电池供电时，应用会尝试用当前容量和放电电流计算一个粗略估算。健康度以 `MaxCapacity / DesignCapacity` 计算。循环剩余量优先采用系统暴露的设计循环上限，缺失时使用 1000 次作为现代 MacBook 电池的参考预算，不代表官方保修判定。应用不会显示电池或适配器序列号。

## 文档

- [产品规格](docs/PRODUCT_SPEC.md)
- [技术设计](docs/TECHNICAL_DESIGN.md)
- [开发计划](docs/DEVELOPMENT_PLAN.md)
