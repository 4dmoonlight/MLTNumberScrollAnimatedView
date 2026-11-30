// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "MLTNumberScrollAnimatedView",
    platforms: [.iOS(.v12)],
    products: [
        .library(name: "MLTNumberScrollAnimatedView", targets: ["MLTNumberScrollAnimatedView"])
    ],
    targets: [
        .target(name: "MLTNumberScrollAnimatedView"),
        .testTarget(name: "MLTNumberScrollAnimatedViewTests", dependencies: ["MLTNumberScrollAnimatedView"])
    ]
)
