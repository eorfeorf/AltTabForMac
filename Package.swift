// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AltTabForMac",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "AltTabForMac", targets: ["AltTabForMac"])],
    dependencies: [.package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.10.1")],
    targets: [
        .target(name: "SwitcherCore"),
        .executableTarget(name: "AltTabForMac", dependencies: ["SwitcherCore", .product(name: "Sparkle", package: "Sparkle")],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]),
        .testTarget(name: "SwitcherCoreTests", dependencies: ["SwitcherCore"]),
        .testTarget(name: "NativeIntegrationTests", dependencies: ["AltTabForMac"])
    ]
)
