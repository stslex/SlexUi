// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SlexUi",
    platforms: [.macOS(.v26)],
    products: [.library(name: "SlexUi", targets: ["SlexUi"])],
    targets: [
        .target(name: "SlexUi"),
        .executableTarget(name: "DesignGallery", dependencies: ["SlexUi"]),
        .testTarget(name: "SlexUiTests", dependencies: ["SlexUi"]),
    ]
)
