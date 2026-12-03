// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "flutter_screen_recording",
    platforms: [
        .iOS("13.0")
    ],
    products: [
        .library(name: "flutter-screen-recording", targets: ["flutter_screen_recording"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "flutter_screen_recording",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ]
        )
    ]
)
