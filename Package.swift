// swift-tools-version: 5.9
// This file is used if you want to build the framework separately.
// For the main Xcode project, the dependency is added via File > Add Package Dependencies.

import PackageDescription

let package = Package(
    name: "LocalLLMChat",
    platforms: [.iOS(.v17)],
    dependencies: [
        // Swift package wrapper around llama.cpp - the primary inference engine
        .package(
            url: "https://github.com/mattt/llama.swift",
            .upToNextMajor(from: "2.8739.0")
        )
    ],
    targets: [
        .target(
            name: "LocalLLMChat",
            dependencies: [
                .product(name: "LlamaSwift", package: "llama.swift")
            ]
        )
    ]
)
