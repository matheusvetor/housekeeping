// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Housekeeping",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(name: "HousekeepingCore", targets: ["HousekeepingCore"]),
        .executable(name: "HousekeepingMac", targets: ["HousekeepingMac"]),
    ],
    targets: [
        .target(name: "HousekeepingCore"),
        .executableTarget(
            name: "HousekeepingMac",
            dependencies: ["HousekeepingCore"]
        ),
        .testTarget(
            name: "HousekeepingCoreTests",
            dependencies: ["HousekeepingCore"]
        ),
    ]
)
