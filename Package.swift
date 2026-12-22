// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Appvidence",
    platforms: [
        .iOS(.v14),
        .macOS(.v12),
    ],
    products: [
        .library(name: "Appvidence", targets: ["Appvidence"]),
    ],
    targets: [
        .target(
            name: "Appvidence",
            path: "sdks/ios/Sources/Appvidence"
        ),
    ]
)
