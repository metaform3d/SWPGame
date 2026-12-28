// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "SWPGame",
    dependencies: [
        .package(name: "Jynx", path: "../Jynx"),
        // Not used in code: it provides the `swift package js` plugin that `jynx web`
        // needs (SwiftPM only offers command plugins of direct dependencies). Keep the version
        // in step with Jynx's Package.swift.
        .package(url: "https://github.com/swiftwasm/JavaScriptKit", exact: "0.65.0"),
    ],
    targets: [
        .executableTarget(
            name: "SWPGame",
            dependencies: [
                .product(name: "Jynx", package: "Jynx"),
            ],
            exclude: ["Assets"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
        .testTarget(name: "SWPGameTests", dependencies: ["SWPGame"]),
    ]
)
