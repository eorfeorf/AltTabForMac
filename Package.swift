// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AltTabForMac",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "AltTabForMac", targets: ["AltTabForMac"])],
    targets: [
        .target(name: "SwitcherCore"),
        .executableTarget(name: "AltTabForMac", dependencies: ["SwitcherCore"]),
        .testTarget(name: "SwitcherCoreTests", dependencies: ["SwitcherCore"]),
        .testTarget(name: "NativeIntegrationTests", dependencies: ["AltTabForMac"])
    ]
)
