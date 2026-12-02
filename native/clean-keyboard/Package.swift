// swift-tools-version: 6.0
import PackageDescription

// The Clean Keyboard extension's executable. CI builds it into extensions/clean-keyboard/bin;
// only that folder reaches a user's Mac, so the sources live here.
let package = Package(
  name: "clean-keyboard",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "CleanKeyboardCore"),
    .executableTarget(name: "clean-keyboard", dependencies: ["CleanKeyboardCore"]),
    .testTarget(name: "CleanKeyboardCoreTests", dependencies: ["CleanKeyboardCore"]),
  ]
)
