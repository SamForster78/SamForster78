// swift-tools-version:5.9
// Runs the game logic's tests without Xcode: `swift test`.
// The iOS app itself is built from Spelloop.xcodeproj, which compiles the same Core files.
import PackageDescription

let package = Package(
    name: "SpelloopCore",
    products: [.library(name: "SpelloopCore", targets: ["SpelloopCore"])],
    targets: [
        .target(name: "SpelloopCore", path: "Spelloop/Core"),
        .testTarget(name: "CoreTests", dependencies: ["SpelloopCore"], path: "Tests/CoreTests"),
    ]
)
