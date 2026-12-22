// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Hanzi",
    platforms: [
        .macOS(.v26),
        .iOS(.v26)
    ],
    products: [
        .library(name: "HanziCore", targets: ["HanziCore"])
    ],
    targets: [
        .target(
            name: "HanziCore",
            path: "Sources/HanziCore"
        ),
        .testTarget(
            name: "HanziCoreTests",
            dependencies: ["HanziCore"],
            path: "Tests/HanziCoreTests"
        )
    ]
)
