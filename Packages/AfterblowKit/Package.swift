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
        // Pixel art made in code: fighters, stages, effects, font. Plain pixel buffers.
        // Optimised even in debug builds: drawn unoptimised, a fight takes seconds to get ready.
        .target(
            name: "AfterblowArt", dependencies: ["AfterblowEngine"],
            swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]),
        // Story, player profile and saving.
        .target(name: "AfterblowData", dependencies: ["AfterblowEngine"]),
        // Entitlements and the store behind them: disabled, mock or StoreKit 2.
        .target(name: "AfterblowStore"),
        // Effects and music computed from simple waves.
        .target(name: "AfterblowSound"),

        .testTarget(name: "AfterblowEngineTests", dependencies: ["AfterblowEngine"]),
        .testTarget(name: "AfterblowArtTests", dependencies: ["AfterblowArt"]),
        .testTarget(name: "AfterblowDataTests", dependencies: ["AfterblowData"]),
        .testTarget(name: "AfterblowStoreTests", dependencies: ["AfterblowStore"]),
        .testTarget(name: "AfterblowSoundTests", dependencies: ["AfterblowSound"]),

    ],
    swiftLanguageModes: [.v6]
)
