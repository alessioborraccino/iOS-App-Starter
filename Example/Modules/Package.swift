// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "PokedexModules",
    defaultLocalization: "en",
    platforms: [.iOS(.v27)],
    products: [
        .library(name: .pokedexNavigation)
    ],
    dependencies: [
        .package(name: "Starter", path: "../.."),
        .package(url: "https://github.com/hmlongco/Factory.git", from: "3.7.1"),
    ],
    targets: [
        .target(
            name: .pokedexNavigation,
            dependencies: [
                .pokedexCore, .pokedexHome, .pokedexDetail, .pokedexSearch, .pokedexSettings, .core, .ui,
                // Feature dependencies
            ],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(
            name: .pokedexCore,
            dependencies: [.networking, .core],
            resources: [.process("PokemonService/Resources/Names.json"), .process("PokemonService/Resources/TypeNames.json")]
        ),
        .target(
            name: .pokedexSettings,
            dependencies: [.pokedexCore, .pokedexUI, .ui, .core],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(
            name: .pokedexUI,
            dependencies: [.pokedexCore, .ui, .core],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(
            name: .pokedexHome,
            dependencies: [.pokedexCore, .pokedexUI, .ui, .core],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(
            name: .pokedexDetail,
            dependencies: [.pokedexCore, .pokedexUI, .ui, .core],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(
            name: .pokedexSearch,
            dependencies: [.pokedexCore, .pokedexUI, .ui, .core],
            resources: [.process("Localizable.xcstrings")]
        ),
        // Feature targets
        .testTarget(
            for: .pokedexNavigation,
            dependencies: [.factoryTesting, .pokedexCore, .core, .ui, .uiTesting]
        ),
        .testTarget(
            for: .pokedexUI,
            dependencies: [.pokedexCore]
        ),
        .testTarget(
            for: .pokedexHome,
            dependencies: [.factoryTesting, .pokedexCore, .core, .networking]
        ),
        .testTarget(
            for: .pokedexSettings,
            dependencies: [.factoryTesting, .pokedexCore, .pokedexUI, .ui, .core, .uiTesting],
            exclude: ["__Snapshots__"]
        ),
        .testTarget(
            for: .pokedexCore,
            dependencies: [.networking, .core]
        ),
        .testTarget(
            for: .pokedexDetail,
            dependencies: [.factoryTesting, .pokedexCore, .core, .networking],
            resources: [.process("Fixtures")]
        ),
        .testTarget(
            for: .pokedexSearch,
            dependencies: [.factoryTesting, .pokedexCore, .networking, .core],
            resources: [.process("Fixtures")]
        ),
    ],
    swiftLanguageModes: [.v6]
)

struct Module: RawRepresentable, Hashable, Sendable {
    let rawValue: String
}

extension Module {
    static let pokedexNavigation = Self(rawValue: "PokedexNavigation")
    static let pokedexCore = Self(rawValue: "PokedexCore")
    static let pokedexSettings = Self(rawValue: "PokedexSettings")
    static let pokedexUI = Self(rawValue: "PokedexUI")
    static let pokedexHome = Self(rawValue: "PokedexHome")
    static let pokedexDetail = Self(rawValue: "PokedexDetail")
    static let pokedexSearch = Self(rawValue: "PokedexSearch")
    // Feature modules
}

extension Product {
    static func library(name: Module) -> Product {
        .library(
            name: name.rawValue,
            targets: [name.rawValue]
        )
    }
}

extension Target {
    static func target(
        name: Module,
        dependencies: [Dependency] = [],
        exclude: [String] = [],
        resources: [Resource]? = nil
    ) -> Target {
        .target(
            name: name.rawValue,
            dependencies: dependencies,
            exclude: exclude,
            resources: resources
        )
    }

    static func testTarget(
        for module: Module,
        dependencies: [Dependency] = [],
        exclude: [String] = [],
        resources: [Resource]? = nil
    ) -> Target {
        .testTarget(
            name: "\(module.rawValue)Tests",
            dependencies: [.module(module)] + dependencies,
            exclude: exclude,
            resources: resources
        )
    }
}

extension Target.Dependency {
    static func module(_ module: Module) -> Self {
        .target(name: module.rawValue)
    }

    // Internal dependencies

    static let pokedexNavigation = Self.module(.pokedexNavigation)
    static let pokedexCore = Self.module(.pokedexCore)
    static let pokedexSettings = Self.module(.pokedexSettings)
    static let pokedexUI = Self.module(.pokedexUI)
    static let pokedexHome = Self.module(.pokedexHome)
    static let pokedexDetail = Self.module(.pokedexDetail)
    static let pokedexSearch = Self.module(.pokedexSearch)

    // External dependencies

    static let networking = Self.product(name: "Networking", package: "Starter")
    static let core = Self.product(name: "Core", package: "Starter")
    static let ui = Self.product(name: "UI", package: "Starter")
    static let uiTesting = Self.product(name: "UITesting", package: "Starter")
    static let factoryTesting = Self.product(name: "FactoryTesting", package: "Factory")
}
