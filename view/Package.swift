// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "PreviewCheck", platforms: [.macOS(.v10_13)], dependencies: [
    .package(name: "Loom", path: "../Loom"), .package(name: "DocumentXPC", path: "../DocumentXPC"), .package(name: "Strings", path: "../Strings"), .package(name: "PlatformMac", path: "../PlatformMac"),
], targets: [
    .target(name: "InstantPageRendering", dependencies: [
        .product(name: "LoomCore", package: "Loom"), .product(name: "LoomUI", package: "Loom"), .product(name: "DocumentXPC", package: "DocumentXPC"), .product(name: "Colors", package: "Strings"), .product(name: "PlatformMac", package: "PlatformMac"),
    ]),
    .testTarget(name: "InstantPageRenderingTests", dependencies: ["InstantPageRendering"]),
])
