// swift-tools-version: 6.0
import Foundation
import PackageDescription

// The UI logic lives in the standalone NativeUIKit package. Inside this repository it is used
// from source; a published copy of the plugin uses the tagged Swift package instead.
let repositoryRoot = URL(fileURLWithPath: #filePath)
    .resolvingSymlinksInPath()
    .deletingLastPathComponent()
    .appendingPathComponent("../../../..")
    .standardized
let localCore = repositoryRoot.appendingPathComponent("native/ios/NativeUIKit")
let coreDependency: Package.Dependency = FileManager.default.fileExists(
    atPath: localCore.appendingPathComponent("Package.swift").path
)
    ? .package(name: "NativeUIKit", path: localCore.path)
    : .package(url: "https://github.com/thesua7/native_ui_kit.git", from: "0.1.0")

let package = Package(
    name: "native_ui_kit",
    platforms: [.iOS("15.0")],
    products: [
        .library(name: "native-ui-kit", targets: ["native_ui_kit"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        coreDependency,
    ],
    targets: [
        .target(
            name: "native_ui_kit",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "NativeUIKit", package: "NativeUIKit"),
            ],
            resources: [.process("PrivacyInfo.xcprivacy")],
            // Pigeon's generated Swift is not yet Swift 6 data-race clean; the bridge stays in
            // Swift 5 mode. The NativeUIKit core it wraps builds in Swift 6 mode.
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
