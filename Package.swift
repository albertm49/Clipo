// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Clipo",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Clipo",
            path: "Sources/Clipo",
            linkerSettings: [.linkedFramework("Carbon")]
        ),
        .testTarget(
            name: "ClipoTests",
            dependencies: ["Clipo"],
            path: "Tests/ClipoTests"
        ),
    ]
)
