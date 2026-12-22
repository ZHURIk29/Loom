// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "qrcheck", platforms: [.macOS(.v13)],
    dependencies: [.package(name: "Loom", path: "Loom"), .package(path: "packages/Strings"), .package(path: "packages/PlatformServices")],
    targets: [
        .target(name: "FoundationUtils"),
        .target(name: "LoomAppKit", dependencies: [.product(name: "LoomCore", package: "Loom"), .product(name: "LoomUI", package: "Loom"), "PlatformServices"]),
        .target(name: "TelegramTheme", dependencies: ["LoomAppKit", .product(name: "LoomCompiler", package: "Loom")]),
        .target(name: "TelegramHelpers", dependencies: ["LoomAppKit", "TelegramTheme", "FoundationUtils", .product(name: "Colors", package: "Strings")]),
        .testTarget(name: "TelegramHelpersTests", dependencies: ["TelegramHelpers", "LoomAppKit"]),
    ])
