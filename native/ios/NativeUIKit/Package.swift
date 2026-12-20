// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NativeUIKit",
    defaultLocalization: "en",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        .library(name: "NativeUIKit", targets: ["NativeUIKit"])
    ],
    targets: [
        .target(
            name: "NativeUIKit",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "NativeUIKitTests",
            dependencies: ["NativeUIKit"]
        )
    ]
)
