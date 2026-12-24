#if os(macOS)
    import Foundation

    struct PackageGraph: Decodable {
        struct Local: Decodable {
            let nameForTargetDependencyResolutionOnly: String?
            let path: String
        }

        struct Dependency: Decodable {
            enum CodingKeys: String, CodingKey { case localPackages = "fileSystem" }
            let localPackages: [Local]?
        }
        struct Target: Decodable {
            let name: String
            let type: String
            let path: String?
            let sources: [String]?
            enum CodingKeys: String, CodingKey {
                case name, type, path, sources, dependencies
                case exclusions = "exclude"
            }
            let exclusions: [String]
            let dependencies: [TargetDependency]
            var directDependencies: [String] { dependencies.map(\.name) }
            var usesStandardLayout: Bool { path == nil && sources == nil }
            var isTest: Bool { type == "test" }
        }

        struct TargetDependency: Decodable {
            let name: String
            let package: String?
            enum Kind: String, CodingKey { case product, target, byName }
            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: Kind.self)
                guard let kind = container.allKeys.first else { throw Failure("Unknown SwiftPM dependency") }
                var fields = try container.nestedUnkeyedContainer(forKey: kind)
                name = try fields.decode(String.self)
                package = kind == .product ? try fields.decodeIfPresent(String.self) : nil
            }
        }
        let name: String
        let dependencies: [Dependency]
        let targets: [Target]
        static func load(_ package: URL) throws -> Self {
            try files.temporaryDirectory.temporary { scratch in
                let json = try run(["swift", "package", "--package-path", package.path, "--scratch-path", scratch.path, "dump-package"])
                return try JSONDecoder().decode(Self.self, from: Data(json.utf8))
            }
        }
    }

    struct Fact: Decodable {
        let path: String
        let line: Int
        let kind: String
        let value: String
        static func inspect(_ paths: [String], in root: URL) throws -> [Fact] {
            let json = try swiftTool("InspectStarter", [], in: root, input: JSONEncoder().encode(paths.sorted()))
            return try JSONDecoder().decode([Fact].self, from: Data(json.utf8))
        }
    }

    struct Plan: Decodable {
        struct Entry: Decodable {
            struct Target: Decodable {
                let identifier: String
                let name: String
                let containerPath: String?
            }
            let target: Target
            enum CodingKeys: String, CodingKey {
                case target
                case isEnabled = "enabled"
                case isParallelizable = "parallelizable"
            }
            let isEnabled: Bool?
            let isParallelizable: Bool?
        }
        let testTargets: [Entry]
        var enabledTargets: [String] { testTargets.filter { $0.isEnabled != false }.map(\.target.identifier).sorted() }
        static func file(in package: URL) throws -> URL {
            let plans = try package.children().filter { $0.pathExtension == "xctestplan" }
            guard plans.count == 1, let plan = plans.first else { throw Failure("Expected one package test plan in Modules.") }
            return plan
        }

        static func read(_ file: URL) throws -> Self { try JSONDecoder().decode(Self.self, from: Data(contentsOf: file)) }
    }
#endif
