// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Walurax",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Walurax", targets: ["Walurax"])
    ],
    targets: [
        .executableTarget(
            name: "Walurax",
            path: "Sources/Walurax",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("WebKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("CoreImage"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("Accelerate"),
                .linkedFramework("CoreMedia")
            ]
        )
    ]
)
