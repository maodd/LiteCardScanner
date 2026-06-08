// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LiteCardScanner",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "LiteCardScanner", targets: ["LiteCardScanner"]),
    ],
    targets: [
        .target(
            name: "LiteCardScanner",
            path: "Sources/LiteCardScanner"
        ),
        .testTarget(
            name: "LiteCardScannerTests",
            dependencies: ["LiteCardScanner"],
            path: "Tests/LiteCardScannerTests"
        ),
    ]
)
