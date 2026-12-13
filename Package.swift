// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "DummyApp",
  platforms: [.iOS("26.0"), .macOS(.v14)],
  products: [
    .library(name: "DummyCore", targets: ["DummyCore"]),
    .library(name: "DummyPresentation", targets: ["DummyPresentation"]),
  ],
  targets: [
    .target(name: "DummyCore", path: "Sources/Core"),
    .target(name: "DummyPresentation", dependencies: ["DummyCore"], path: "Sources/Presentation"),
    .testTarget(name: "DummyCoreTests", dependencies: ["DummyCore"]),
    .testTarget(name: "DummyPresentationTests", dependencies: ["DummyCore", "DummyPresentation"]),
  ],
  swiftLanguageModes: [.v6]
)
