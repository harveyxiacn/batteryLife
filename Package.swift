// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BatteryLife",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "BatteryLife", targets: ["BatteryLife"]),
        .library(name: "BatteryLifeCore", targets: ["BatteryLifeCore"])
    ],
    targets: [
        .target(
            name: "BatteryLifeCore",
            linkerSettings: [
                .linkedFramework("IOKit")
            ]
        ),
        .executableTarget(
            name: "BatteryLife",
            dependencies: ["BatteryLifeCore"],
            linkerSettings: [
                .linkedFramework("AppKit")
            ]
        ),
        .testTarget(
            name: "BatteryLifeCoreTests",
            dependencies: ["BatteryLifeCore"]
        )
    ]
)
