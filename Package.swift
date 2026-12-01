// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Glori",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Glori", targets: ["Glori"])
    ],
    targets: [
        .executableTarget(
            name: "Glori",
            path: "Sources/Glori",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Carbon"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
