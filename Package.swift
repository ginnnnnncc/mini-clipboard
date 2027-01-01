// swift-tools-version:6.2
import PackageDescription

let package = Package(
    name: "MiniClipboard",
    platforms: [.macOS(.v26)],
    targets: [
        .executableTarget(
            name: "MiniClipboard",
            path: "Sources/MiniClipboard",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
