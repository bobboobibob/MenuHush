// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MenuHushCore",
    platforms: [.macOS(.v26)],
    products: [.library(name: "MenuHushCore", targets: ["MenuHushCore"])],
    targets: [
        .target(name: "MenuHushCore"),
        .testTarget(name: "MenuHushCoreTests", dependencies: ["MenuHushCore"])
    ]
)
