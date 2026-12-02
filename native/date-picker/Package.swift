// swift-tools-version: 6.0
import PackageDescription

// The Date Picker extension's executable. CI builds it into extensions/date-picker/bin; only that
// folder reaches a user's Mac, so the sources live here.
let package = Package(
  name: "date-picker",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "DatePickerCore"),
    .executableTarget(name: "date-picker", dependencies: ["DatePickerCore"]),
    .testTarget(name: "DatePickerCoreTests", dependencies: ["DatePickerCore"]),
  ]
)
