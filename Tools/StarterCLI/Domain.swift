#if os(macOS)
    import Foundation

    struct Domain {
        let root: URL
        let module: String
        let model: String
        let isRepository: Bool
        var package: URL { root.child("Modules") }
        var source: URL { package.child("Sources/" + module) }
        var tests: URL { package.child("Tests/" + module + "Tests") }
        var kind: String { isRepository ? "Repository" : "Service" }

        static func generate(_ command: String, _ arguments: ArgumentList) throws {
            var args = arguments
            let module = try identifier(args.required("--module"))
            let isDryRun = args.hasFlag("--dry-run")
            let isRepository = command == "add-repository"
            let isList = isRepository && args.hasFlag("--list")
            var fields: [String] = []
            let url = isRepository ? try args.required("--url") : ""
            if isRepository {
                while let field = try args.option("--field") { fields.append(field) }
            }
            let paths = try args.positional(2)
            let domain = try Domain(root: URL(fileURLWithPath: paths[0]).canonical, module: module, model: identifier(paths[1]), isRepository: isRepository)
            try domain.validatePaths()
            let values = try isRepository ? domain.repositoryValues(url, fields: fields, isList: isList) : domain.serviceValues()
            try domain.generate(values, isDryRun: isDryRun)
        }

        func validatePaths() throws {
            let manifest = package.child("Package.swift")
            try require(source.hasDirectoryPath && tests.hasDirectoryPath && manifest.exists, "Expected an existing feature and test target.")
            for path in [package, source, tests, source.folder, tests.folder, manifest, source.child("Mocks.generated.swift")] {
                try require(!path.isLink, "Refusing to edit link " + path.path)
            }
            let plan = try Plan.read(Plan.file(in: package))
            try require(plan.enabledTargets.contains(module + "Tests"), "Expected \(module)Tests in the test plan.")
        }

        func generate(_ values: [String: String], isDryRun: Bool) throws {
            let manifest = package.child("Package.swift")
            let original = try manifest.read()
            let updated = isRepository ? try addingDependencies(original) : original
            let templates = starter.child("Skills/ios-starter-" + kind.lowercased() + "/assets")
            let paths = [(source.child(model + kind + ".swift"), kind + ".swift.in"), (tests.child(model + kind + "Tests.swift"), kind + "Tests.swift.in")]
            try root.temporary { stage in
                try source.copy(to: stage.child("Sources/" + module))
                try stage.child("Package.swift").write(updated)
                for (file, template) in paths {
                    try require(!file.exists, "Refusing to overwrite " + file.path)
                    let output = stage.child(file.relative(to: package))
                    let text = try templates.child(template).read()
                        .replacing(/__([A-Z]+)__/) { match in
                            guard let value = values[String(match.1)] else { throw Failure("Missing value for \(match.0)") }
                            return value
                        }
                    try output.write(text)
                    try run(["xcrun", "swiftc", "-parse", output.path])
                    try run(["xcrun", "swift", "format", "format", "--in-place", "--configuration", starter.child(".swift-format").path, output.path])
                }
                try validateTargets(PackageGraph.load(stage))
                try swiftTool("GenerateMocks", ["--package", stage.path])
                var outputs = paths.map { $0.0 } + [source.child("Mocks.generated.swift")]
                if original != updated { outputs.append(manifest) }
                for file in outputs { print(file.path) }
                if !isDryRun { try publish(outputs.map { (stage.child($0.relative(to: package)), $0) }, app: root) }
            }
        }

        func validateTargets(_ graph: PackageGraph) throws {
            for (name, type) in [(module, "regular"), (module + "Tests", "test")] {
                guard let target = graph.targets.first(where: { $0.name == name }), target.type == type, target.usesStandardLayout else {
                    throw Failure("Expected a standard \(type) target with automatic discovery: \(name)")
                }
                for product in isRepository ? ["Core", "Networking"] : ["Core"] {
                    let matches = target.dependencies.filter { $0.name == product && $0.package == "Starter" }
                    try require(matches.count == 1, "Expected exactly one Starter \(product) dependency in \(name).")
                }
                if target.isTest { try require(target.directDependencies.contains(module), "\(name) must depend on \(module).") }
            }
        }
    }
#endif
