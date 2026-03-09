// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CameraControl",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "CameraControl",
            path: "Sources/CameraControl",
            exclude: ["Info.plist", "AppIcon.icns"]
        )
    ]
)
