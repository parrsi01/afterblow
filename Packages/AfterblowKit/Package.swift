// swift-tools-version: 6.0
import PackageDescription

// AfterblowKit holds everything that does not need UIKit, SwiftUI or SpriteKit, so it
// builds and tests from the command line on any machine with a Swift 6 toolchain:
//
//     swift test --package-path Packages/AfterblowKit
//
let package = Package(
    name: "AfterblowKit",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        .library(name: "AfterblowEngine", targets: ["AfterblowEngine"]),
        .library(name: "AfterblowArt", targets: ["AfterblowArt"]),
        .library(name: "AfterblowData", targets: ["AfterblowData"]),
        .library(name: "AfterblowStore", targets: ["AfterblowStore"]),
        .library(name: "AfterblowSound", targets: ["AfterblowSound"]),
    ],
    targets: [
        // The fight: deterministic, 60 ticks a second. No Foundation, no clock.
        .target(name: "AfterblowEngine"),
        // Pictures: fighters and stages rendered in Blender (Tools/Blender), effects and
        // lettering drawn in code. Plain pixel buffers, nothing of UIKit.
        // Optimised even in debug builds: unpacked unoptimised, a fight takes seconds to get ready.
        .target(
            name: "AfterblowArt", dependencies: ["AfterblowEngine"], resources: [.copy("Renders")],
            swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]),
        // Story, player profile and saving.
        .target(name: "AfterblowData", dependencies: ["AfterblowEngine"]),
        // What is sold, what the player owns, and the store behind it: none, a pretend one or
        // StoreKit 2.
        .target(name: "AfterblowStore", dependencies: ["AfterblowEngine"]),
        // Effects and music computed from simple waves. Millions of samples, so optimised
        // in debug builds too.
        .target(
            name: "AfterblowSound", dependencies: ["AfterblowEngine"],
            swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]),

        .testTarget(name: "AfterblowEngineTests", dependencies: ["AfterblowEngine"]),
        .testTarget(name: "AfterblowArtTests", dependencies: ["AfterblowArt", "AfterblowData", "AfterblowSound"]),
        .testTarget(name: "AfterblowDataTests", dependencies: ["AfterblowData"]),
        .testTarget(name: "AfterblowStoreTests", dependencies: ["AfterblowStore"]),
        .testTarget(name: "AfterblowSoundTests", dependencies: ["AfterblowSound", "AfterblowEngine"]),
    ],
    swiftLanguageModes: [.v6]
)
