// swift-tools-version: 6.0
import PackageDescription

// The Color Picker extension's executable. CI builds it into extensions/color-picker/bin; only
// that folder reaches a user's Mac, so the sources live here.
let package = Package(
  name: "color-picker",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "ColorPickerCore"),
    .executableTarget(name: "color-picker", dependencies: ["ColorPickerCore"]),
    .testTarget(name: "ColorPickerCoreTests", dependencies: ["ColorPickerCore"]),
  ]
)
