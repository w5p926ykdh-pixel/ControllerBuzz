// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "ControllerBuzz",
    platforms: [.macOS(.v11)],
    targets: [
        .executableTarget(name: "ControllerBuzz", path: "Sources/ControllerBuzz")
    ]
)
