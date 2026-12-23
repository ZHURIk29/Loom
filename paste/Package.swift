// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "pastecheck", platforms: [.macOS(.v13)], targets: [
    .target(name: "InputView"), .target(name: "RichTextPasteCore"), .target(name: "DocumentRecords"),
    .target(name: "Old", dependencies: ["InputView"]),
    .target(name: "DocumentXPC", dependencies: ["DocumentRecords"]),
    .target(name: "InputTextView", dependencies: ["InputView", "RichTextPasteCore"]),
    .testTarget(name: "CompareTests", dependencies: ["Old", "InputView", "InputTextView", "DocumentXPC", "DocumentRecords"]),
])
