#if os(macOS)
    import Darwin
    import Foundation

    private let usage = """
        swift run GenerateScene <Scene> --module <Module> [--package <path>] [--style simple|medium|full|detail] [--dry-run] [--json]
        Generate a SwiftUI scene and tests in existing SwiftPM targets. The package defaults to the current directory.
        """

    private struct Failure: Error, CustomStringConvertible {
        let description: String
        init(_ message: String) { description = message }
    }

    private struct GenerationConfiguration {
        let style: String
        let scene: String
        let module: String
        let package: URL
        let isDryRun: Bool
        let usesJSON: Bool

        init(_ arguments: [String]) throws {
            var args = arguments[...]
            guard let name = args.popFirst(), name.range(of: #"^[A-Z][A-Za-z0-9]*\z"#, options: .regularExpression) != nil else {
                throw Failure("Use an UpperCamelCase scene name.\n\(usage)")
            }
            var values: [String: String] = [:]
            while let key = args.popFirst() {
                guard values[key] == nil else { throw Failure("Duplicate option \(key)") }
                switch key {
                    case "--module", "--package", "--style":
                        guard let value = args.popFirst(), !value.isEmpty, !value.hasPrefix("--") else {
                            throw Failure("Missing value for \(key)")
                        }
                        values[key] = value
                    case "--dry-run", "--json": values[key] = "true"
                    default: throw Failure("Unknown option \(key)\n\(usage)")
                }
            }
            guard let target = values["--module"], target.range(of: #"^[A-Za-z][A-Za-z0-9_]*\z"#, options: .regularExpression) != nil else {
                throw Failure("Supply --module with a Swift module name.\n\(usage)")
            }
            style = values["--style"] ?? "full"
            guard ["simple", "medium", "full", "detail"].contains(style) else { throw Failure(usage) }
            scene = name
            module = target
            package = URL(fileURLWithPath: values["--package"] ?? ".", isDirectory: true).standardizedFileURL.resolvingSymlinksInPath()
            isDryRun = values["--dry-run"] != nil
            usesJSON = values["--json"] != nil
        }
    }

    private func validateTargets(_ options: GenerationConfiguration) throws {
        let manifest = options.package.appendingPathComponent("Package.swift")
        guard FileManager.default.fileExists(atPath: manifest.path) else { throw Failure("Missing \(manifest.path)") }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        process.arguments = ["swift", "package", "--package-path", options.package.path, "dump-package"]
        let pipe = Pipe()
        process.standardOutput = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0,
            let package = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let targets = package["targets"] as? [[String: Any]]
        else { throw Failure("Could not read \(manifest.path)") }

        for isTestTarget in [false, true] {
            let name = options.module + (isTestTarget ? "Tests" : "")
            let type = isTestTarget ? "test" : "regular"
            let required = isTestTarget ? [options.module] : ["Core", "UI"]
            guard let target = targets.first(where: { $0["name"] as? String == name && $0["type"] as? String == type }),
                target["path"] == nil, target["sources"] == nil
            else { throw Failure("Expected an existing \(type) target \(name) with automatic source discovery and a standard path.") }
            let dependencies = target["dependencies"] as? [[String: [Any]]] ?? []
            for dependency in required where !dependencies.contains(where: { $0.values.contains { $0.first as? String == dependency } }) {
                throw Failure("\(name) must depend on \(dependency).")
            }
        }
    }

    private struct Output {
        let destination: URL
        let contents: Data
    }

    private func plan(_ options: GenerationConfiguration) throws -> [Output] {
        let manager = FileManager.default
        let templates = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Templates")
        var outputs: [Output] = []
        for isTestTarget in [false, true] {
            let module = options.module
            let scene = options.scene
            let directory = options.package.appendingPathComponent(isTestTarget ? "Tests/\(module)Tests" : "Sources/\(module)")
            var isDirectory: ObjCBool = false
            guard manager.fileExists(atPath: directory.path, isDirectory: &isDirectory), isDirectory.boolValue else {
                throw Failure("Missing target directory \(directory.path)")
            }
            let folder = isTestTarget ? directory : directory.appendingPathComponent("Scenes/\(scene)")
            guard folder.resolvingSymlinksInPath().path == folder.path,
                directory.appendingPathComponent("Scenes").resolvingSymlinksInPath().path == directory.appendingPathComponent("Scenes").path
            else { throw Failure("Refusing to follow a symlink under \(directory.path)") }
            let template: String
            switch options.style {
                case "full", "detail":
                    let prefix = options.style == "detail" ? "Detail " : ""
                    template = prefix + (isTestTarget ? "Scene Tests.xctemplate" : "Scene.xctemplate")
                default:
                    template = options.style + (isTestTarget ? "/Tests" : "/Sources")
            }
            let bundle = templates.appendingPathComponent(template)
            let files = try manager.contentsOfDirectory(atPath: bundle.path).filter { $0.hasSuffix(".swift") }.sorted()
            let sourceCounts = ["simple": 1, "medium": 3, "full": 5, "detail": 5]
            guard files.count == (isTestTarget ? 1 : sourceCounts[options.style]) else { throw Failure("Incomplete template \(bundle.path)") }
            for file in files {
                let name = file.replacingOccurrences(of: "___FILEBASENAME___", with: scene)
                let destination = folder.appendingPathComponent(name)
                let source = try String(contentsOf: bundle.appendingPathComponent(file), encoding: .utf8)
                    .replacingOccurrences(of: "___VARIABLE_productName___", with: scene)
                    .replacingOccurrences(of: "___VARIABLE_moduleName___", with: module)
                guard name.hasPrefix(scene), !name.contains("___"), !source.contains("___") else {
                    throw Failure("Unsupported placeholder in \(file)")
                }
                guard !manager.fileExists(atPath: destination.path), (try? manager.destinationOfSymbolicLink(atPath: destination.path)) == nil else {
                    throw Failure("Refusing to overwrite \(destination.path)")
                }
                outputs.append(Output(destination: destination, contents: Data(source.utf8)))
            }
        }
        return outputs
    }

    private func generate(_ options: GenerationConfiguration) throws {
        try validateTargets(options)
        let outputs = try plan(options)
        let paths = outputs.map(\.destination.path)
        if !options.isDryRun {
            var writtenFiles: [URL] = []
            let newFolders = Set(outputs.map { $0.destination.deletingLastPathComponent() })
                .filter { !FileManager.default.fileExists(atPath: $0.path) }
            do {
                for file in outputs {
                    try FileManager.default.createDirectory(at: file.destination.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try file.contents.write(to: file.destination, options: .withoutOverwriting)
                    writtenFiles.append(file.destination)
                }
                // Standalone packages and temporary feature staging areas have no app workspace.
                let app = options.package.deletingLastPathComponent()
                if options.package.lastPathComponent == "Modules",
                    try FileManager.default.contentsOfDirectory(atPath: app.path)
                        .contains(where: {
                            $0.hasSuffix(".xcworkspace")
                                && FileManager.default.fileExists(
                                    atPath: options.package.appendingPathComponent(String($0.dropLast(".xcworkspace".count)) + ".xctestplan").path
                                )
                        })
                {
                    let starter = URL(fileURLWithPath: #filePath)
                        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                    let audit = Process()
                    audit.executableURL = starter.appendingPathComponent("Skills/ios-starter-audit/scripts/audit")
                    audit.arguments = [app.path]
                    audit.standardOutput = FileHandle.standardError
                    try audit.run()
                    audit.waitUntilExit()
                    guard audit.terminationStatus == 0 else { throw Failure("Starter audit failed. Rolling back scene generation.") }
                }
            } catch {
                for url in writtenFiles { try? FileManager.default.removeItem(at: url) }
                for folder in newFolders { _ = rmdir(folder.path) }
                throw error
            }
        }
        if options.usesJSON {
            let data = try JSONSerialization.data(withJSONObject: ["dryRun": options.isDryRun, "files": paths], options: [.sortedKeys, .withoutEscapingSlashes])
            print(String(decoding: data, as: UTF8.self))
        } else {
            for path in paths { print(options.isDryRun ? "Would create \(path)" : "Created \(path)") }
        }
    }

    do {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if arguments == ["--help"] { print(usage) } else { try generate(GenerationConfiguration(arguments)) }
    } catch {
        FileHandle.standardError.write(Data("GenerateScene: \(error)\n".utf8))
        exit(1)
    }
#else
    print("Run GenerateScene on My Mac.")
#endif
