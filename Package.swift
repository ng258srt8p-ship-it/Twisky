// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Twisky",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Twisky", targets: ["Twisky"]),
        .executable(name: "TwiskyV2", targets: ["TwiskyV2"]),
        .executable(name: "TwiskyCmd", targets: ["TwiskyCmd"]),
        .library(name: "TwiskyKit", targets: ["TwiskyKit"]),
        .library(name: "TwiskyKitV2", targets: ["TwiskyKitV2"]),
    ],
    dependencies: [
        .package(url: "https://github.com/SwiftPackageIndex/SemanticVersion.git", from: "0.3.0"),
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.2.0"),
        .package(url: "https://github.com/scottrhoyt/SwiftyTextTable.git", from: "0.9.0"),
        .package(url: "https://github.com/jkandzi/Progress.swift.git", from: "0.4.0"),
    ],
    targets: [
        .executableTarget(
            name: "Twisky",
            dependencies: ["TwiskyKit"],
            resources: [.process("Resources")]
        ),
        .executableTarget(
            name: "TwiskyV2",
            dependencies: ["TwiskyKitV2"],
            plugins: []
        ),
        .executableTarget(
            name: "TwiskyCmd",
            dependencies: [
                "TwiskyKit",
                "SemanticVersion",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                "SwiftyTextTable",
                .product(name: "Progress", package: "Progress.swift"),
            ]
        ),
        .target(
            name: "TwiskyKit",
            dependencies: ["SemanticVersion"]
        ),
        .target(
            name: "TwiskyKitV2",
            dependencies: []
        ),
        .testTarget(
            name: "TwiskyKitTests",
            dependencies: ["TwiskyKit"]
        ),
        .testTarget(
            name: "TwiskyKitV2Tests",
            dependencies: ["TwiskyKitV2"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
