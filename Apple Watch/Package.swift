// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ArcheryCore",
    platforms: [
        .macOS(.v13),
        .watchOS(.v10)
    ],
    products: [
        .library(
            name: "ArcheryCore",
            targets: ["ArcheryCore"]
        )
    ],
    targets: [
        .target(
            name: "ArcheryCore",
            path: "ArcheryTimerWatch/Core",
            linkerSettings: [
                .linkedLibrary("z")
            ]
        ),
        .testTarget(
            name: "ArcheryCoreTests",
            dependencies: ["ArcheryCore"],
            path: "Tests/ArcheryCoreTests"
        )
    ]
)
