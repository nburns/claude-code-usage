// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "usage",
    platforms: [.macOS(.v13)],
    targets: [
        .target(
            name: "UsageCore",
            path: "Sources/UsageCore"
        ),
        .executableTarget(
            name: "usage",
            dependencies: ["UsageCore"],
            path: "Sources/Usage"
        ),
        .testTarget(
            name: "UsageTests",
            dependencies: ["UsageCore"],
            path: "Tests/UsageTests"
        )
    ]
)
