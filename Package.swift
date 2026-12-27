// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CopasLahTests",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "CopasLahCore",
            path: "CopasLah",
            exclude: [
                "Assets.xcassets",
                "AppDelegate.swift",
                "ContentView.swift",
                "CopasLahApp.swift",
                "HotkeyController.swift",
                "LaunchAtLogin.swift",
                "PasteboardWatcher.swift",
            ]
        ),
        .testTarget(
            name: "CopasLahTests",
            dependencies: ["CopasLahCore"],
            path: "Tests/CopasLahTests"
        ),
    ]
)
