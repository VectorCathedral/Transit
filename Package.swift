// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Transit",
    platforms: [
        .iOS(.v18),
    ],
    products: [
        // xtool turns this one library product into the iPhone app.
        .library(name: "Transit", targets: ["Transit"]),
    ],
    targets: [
        .target(
            name: "Transit",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
