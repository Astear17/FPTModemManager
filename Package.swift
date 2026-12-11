// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ModemCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "ModemCore", targets: ["ModemCore"])],
    targets: [
        .target(name: "ModemCore", path: "Sources/ModemCore"),
        .testTarget(name: "ModemCoreTests", dependencies: ["ModemCore"], path: "Tests/ModemCoreTests", resources: [.copy("Fixtures")])
    ]
)
