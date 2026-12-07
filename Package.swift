// swift-tools-version:6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

// No MainActor default isolation: it would change the isolation of the public API.
let swiftSettings: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
    name: "MisoDefaultsWrapper",
    platforms: [.macOS(.v10_15),
                .iOS(.v13),
                .tvOS(.v13),
                .watchOS(.v6)],
    products: [
        // Products define the executables and libraries produced by a package, and make them visible to other packages.
        .library(
            name: "MisoDefaultsWrapper",
            targets: ["MisoDefaultsWrapper"]),
    ],
    dependencies: [
        // Dependencies declare other packages that this package depends on.
        // .package(url: /* package url */, from: "1.0.0"),
    ],
    targets: [
        // Targets are the basic building blocks of a package. A target can define a module or a test suite.
        // Targets can depend on other targets in this package, and on products in packages which this package depends on.
        .target(
            name: "MisoDefaultsWrapper",
            dependencies: [],
            swiftSettings: swiftSettings),
        .testTarget(
            name: "MisoDefaultsWrapperTests",
            dependencies: ["MisoDefaultsWrapper"],
            swiftSettings: swiftSettings)
    ],
    swiftLanguageModes: [.v6]
)
