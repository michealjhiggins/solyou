// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SolyouCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "SolyouCore", targets: ["SolyouCore"]),
    ],
    targets: [
        .target(name: "SolyouCore"),
        .testTarget(name: "SolyouCoreTests", dependencies: ["SolyouCore"]),
    ]
)
