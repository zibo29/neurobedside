// swift-tools-version:5.9
// NeuroCore: pure-Swift clinical logic (no UI, no networking).
// Kept separate from the SwiftUI app so scoring/classification rules can be unit-tested
// on any platform (macOS or Linux) and audited independently.
import PackageDescription

let package = Package(
    name: "NeuroCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "NeuroCore", targets: ["NeuroCore"])
    ],
    targets: [
        .target(name: "NeuroCore"),
        .testTarget(name: "NeuroCoreTests", dependencies: ["NeuroCore"])
    ]
)
