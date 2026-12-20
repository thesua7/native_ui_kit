// swift-tools-version: 6.0
// Root manifest so `.package(url: "https://github.com/thesua7/native_ui_kit.git", ...)` resolves.
// The sources live in native/ios/NativeUIKit, which is also a package of its own.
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
            path: "native/ios/NativeUIKit/Sources/NativeUIKit",
            resources: [.process("Resources")]
        )
    ]
)
