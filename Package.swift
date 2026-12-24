// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "iOS-App-Starter",
    platforms: [.iOS(.v27), .macOS(.v27)],
    products: [
        .executable(name: .generateMocks),
        .executable(name: .generateScene),
        .library(name: .core),
        .library(name: .ui),
        .library(name: .uiTesting),
        .library(name: .networking),
        .library(name: .appLogging),
    ],
    dependencies: [
        .package(
            url: "https://github.com/swiftlang/swift-syntax",
            from: "604.0.0"
        ),
        .package(
            url: "https://github.com/hmlongco/Factory.git",
            from: "3.7.1"
        ),
        .package(
            url: "https://github.com/apple/swift-log.git",
            from: "1.18.0"
        ),
        .package(
            url: "https://github.com/pointfreeco/swift-snapshot-testing.git",
            from: "1.18.0"
        ),
    ],
    targets: [
        .executableTarget(name: "StarterCLI", path: "Tools/StarterCLI"),
        .executableTarget(
            name: .generateMocks,
            dependencies: .syntaxTools,
            path: "Tools/GenerateMocks"
        ),
        .executableTarget(
            name: "LintTests",
            dependencies: .syntaxTools,
            path: "Tools/LintTests"
        ),
        .executableTarget(
            name: "InspectStarter",
            dependencies: .syntaxTools,
            path: "Tools/InspectStarter"
        ),
        .executableTarget(
            name: .generateScene,
            path: "Tools/GenerateScene"
        ),
        .target(
            name: .core,
            dependencies: [.factory],
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
        .target(
            name: .ui,
            dependencies: [.core, .networking],
            exclude: ["README.md"],
            resources: [.process("Resources")]
        ),
        .target(
            name: .networking,
            dependencies: [.core]
        ),
        .target(
            name: .appLogging,
            dependencies: [.core, .swiftLog]
        ),
        .target(
            name: .uiTesting,
            dependencies: [.ui, .snapshotTesting]
        ),
        .testTarget(
            for: .ui,
            dependencies: [
                .uiTesting,
                .core,
                .networking,
                .factoryTesting,
            ],
            exclude: ["__Snapshots__"]
        ),
        .testTarget(
            for: .core,
            dependencies: [.factory, .factoryTesting]
        ),
        .testTarget(
            for: .networking,
            dependencies: [.core]
        ),
        .testTarget(
            for: .appLogging,
            dependencies: [.core, .factoryTesting]
        ),
    ],
    swiftLanguageModes: [.v6]
)

struct Module: RawRepresentable, Hashable, Sendable {
    let rawValue: String
}

extension Module {
    static let core = Self(rawValue: "Core")
    static let ui = Self(rawValue: "UI")
    static let uiTesting = Self(rawValue: "UITesting")
    static let networking = Self(rawValue: "Networking")
    static let appLogging = Self(rawValue: "AppLogging")
    static let generateMocks = Self(rawValue: "GenerateMocks")
    static let generateScene = Self(rawValue: "GenerateScene")
}

extension Product {
    static func library(name: Module) -> Product {
        .library(
            name: name.rawValue,
            targets: [name.rawValue]
        )
    }

    static func executable(name: Module) -> Product {
        .executable(
            name: name.rawValue,
            targets: [name.rawValue]
        )
    }
}

extension Target {
    static func target(
        name: Module,
        dependencies: [Dependency] = [],
        path: String? = nil,
        exclude: [String] = [],
        resources: [Resource]? = nil
    ) -> Target {
        .target(
            name: name.rawValue,
            dependencies: dependencies,
            path: path,
            exclude: exclude,
            resources: resources
        )
    }

    static func executableTarget(
        name: Module,
        dependencies: [Dependency] = [],
        path: String? = nil
    ) -> Target {
        .executableTarget(
            name: name.rawValue,
            dependencies: dependencies,
            path: path
        )
    }

    static func testTarget(
        for module: Module,
        dependencies: [Dependency] = [],
        exclude: [String] = []
    ) -> Target {
        .testTarget(
            name: "\(module.rawValue)Tests",
            dependencies: [.module(module)] + dependencies,
            exclude: exclude
        )
    }
}

extension Target.Dependency {
    static func module(_ module: Module) -> Self {
        .target(name: module.rawValue)
    }

    // Internal dependencies

    static let core = Self.module(.core)
    static let ui = Self.module(.ui)
    static let uiTesting = Self.module(.uiTesting)
    static let networking = Self.module(.networking)
    static let appLogging = Self.module(.appLogging)

    // External dependencies

    static let factory = Self.product(
        name: "FactoryKit",
        package: "Factory"
    )

    static let factoryTesting = Self.product(
        name: "FactoryTesting",
        package: "Factory"
    )

    static let swiftLog = Self.product(
        name: "Logging",
        package: "swift-log"
    )

    static let snapshotTesting = Self.product(
        name: "SnapshotTesting",
        package: "swift-snapshot-testing"
    )
}

extension Array where Element == Target.Dependency {
    static var syntaxTools: Self {
        [
            .product(name: "SwiftParser", package: "swift-syntax", condition: .when(platforms: [.macOS])),
            .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(platforms: [.macOS])),
        ]
    }
}
