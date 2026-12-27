// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Gliss",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Gliss", targets: ["Gliss"])
    ],
    targets: [
        .executableTarget(
            name: "Gliss",
            path: "Sources/Gliss",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("CoreVideo"),
                .linkedFramework("IOKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("Carbon")
            ]
        )
    ]
)
