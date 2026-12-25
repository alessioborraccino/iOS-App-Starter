#if os(macOS)
    import Foundation

    extension String {
        func inserting(_ text: String, before marker: String) throws -> String {
            try require(components(separatedBy: marker).count == 2, "Expected one insertion point: \(marker)")
            return replacingOccurrences(of: marker, with: text + "\n" + marker)
        }
        var lowerCamel: String { prefix(1).lowercased() + dropFirst() }
    }

    struct Feature {
        let root: URL
        let app: String
        let name: String
        let style: String
        var module: String { app + name }
        var source: String { "Sources/" + module }
        var tests: String { "Tests/" + module + "Tests" }

        func manifest(_ original: String) throws -> String {
            var text = original
            let marker = "    // Feature modules"
            let usesTypedModules = text.contains(marker)
            if usesTypedModules {
                text = try text.inserting("    static let \(module.lowerCamel) = Self(rawValue: \"\(module)\")", before: marker)
            }
            let target = usesTypedModules ? "." + module.lowerCamel : "\"\(module)\""
            let dependency = usesTypedModules ? ".module(\(target))" : target
            let test = usesTypedModules ? ".testTarget(for: \(target))" : ".testTarget(name: \"\(module)Tests\", dependencies: [\(target)])"
            return try text.inserting("                \(dependency),", before: "                // Feature dependencies")
                .inserting(
                    """
                            .target(
                                name: \(target),
                                dependencies: [\(usesTypedModules ? ".core, .ui" : "core, ui")],
                                resources: [.process("Localizable.xcstrings")]
                            ),
                            \(test),
                    """,
                    before: "        // Feature targets"
                )
        }

        func generate(shouldSkipRoute: Bool = false) throws {
            let package = root.child("Modules")
            let navigation = "Sources/\(app)Navigation/RootView.swift"
            let plan = app + ".xctestplan"
            for path in [source, tests] { try require(!package.child(path).exists, "Target already exists: " + path) }
            try root.temporary { stage in
                try stage.child("Package.swift").write(manifest(package.child("Package.swift").read()))
                var outputs = [source, tests, "Package.swift", plan]
                if !shouldSkipRoute {
                    var view = try package.child(navigation).read().inserting("import " + module, before: "// Feature imports")
                    let key = name.lowerCamel + "Configurator"
                    let selection = name.lowerCamel + "Selection"
                    let properties = "    // Feature properties"
                    let destinations = "            // Feature destinations"
                    let links = "                // Feature links"
                    let usesInjection = view.contains(properties)
                    if usesInjection {
                        view = try view.inserting("    @Injected(\\.configure\(name)) private var \(key): any \(name)Configuring", before: properties)
                    }
                    if style == "detail" {
                        try require(usesInjection && view.contains(destinations), "Missing detail navigation markers. Use --no-route and connect the selection manually.")
                        view = try view.inserting("    @State private var \(selection): \(name)Screen.Context?", before: properties)
                            .inserting("                Button { \(selection) = \(key).makeContext(for: 1) } label: { \(name)Screen.navigationLabel }", before: links)
                            .inserting("            .navigationDestination(item: $\(selection)) { \(key).makeScreen($0) }", before: destinations)
                    } else if name != "Home" {
                        let factory = usesInjection ? key : "DIContainer.shared.configure\(name)()"
                        view = try view.inserting("                NavigationLink { \(factory).makeScreen() } label: { \(name)Screen.navigationLabel }", before: links)
                    }
                    try stage.child(navigation).write(view)
                    outputs.append(navigation)
                }
                var config = try package.child(plan).json()
                guard var entries = config["testTargets"] as? [Object] else { throw Failure("Invalid test plan.") }
                entries.append(["parallelizable": true, "target": ["containerPath": "container:", "identifier": module + "Tests", "name": module + "Tests"]])
                config["testTargets"] = entries
                try stage.child(plan).writeJSON(config)
                try scene(stage, needsLabel: !shouldSkipRoute && name != "Home")
                try publish(outputs.map { (stage.child($0), package.child($0)) }, app: root)
            }
        }

        func scene(_ stage: URL, needsLabel: Bool) throws {
            try stage.child(source).makeDirectory()
            try stage.child(tests).makeDirectory()
            try swiftTool("GenerateScene", [name, "--style", style, "--module", module, "--package", stage.path])
            let title = name == "Home" ? "Hello, World!" : name
            var strings: Object = [:]
            for key in style == "medium" ? [title, "Reset"] : [title] {
                strings[key] = ["extractionState": "manual", "localizations": ["en": ["stringUnit": ["state": "translated", "value": key]]]]
            }
            try stage.child(source + "/Localizable.xcstrings").writeJSON(["sourceLanguage": "en", "version": "1.0", "strings": strings])
            let scene = stage.child(source + "/Scenes/" + name)
            let screen = scene.child(name + "Screen.swift")
            if style == "full" || style == "detail" {
                let interactor = scene.child(name + "Interactor.swift")
                let literal = "\"\(name)\""
                let text = try interactor.read()
                try require(text.components(separatedBy: literal).count == 2, "Unexpected template: " + interactor.path)
                let localized = "String(localized: \"\(title)\", bundle: .module)"
                try interactor.write("import Foundation\n\n/// @mocked\n" + text.replacingOccurrences(of: literal, with: localized))
                if title != name {
                    let test = stage.child(tests + "/" + name + "InteractorTests.swift")
                    try test.write(test.read().replacingOccurrences(of: literal, with: "\"\(title)\""))
                }
            } else {
                try screen.write(
                    screen.read()
                        .replacingOccurrences(of: "Text(\"\(name)\")", with: "Text(\"\(title)\", bundle: .module)")
                        .replacingOccurrences(of: "Button(\"Reset\", action: model.reset)", with: "Button(action: model.reset) { Text(\"Reset\", bundle: .module) }")
                )
            }
            if needsLabel {
                try screen.write(screen.read() + "\nextension \(name)Screen {\n    package static var navigationLabel: Text { Text(\"\(title)\", bundle: .module) }\n}\n")
            }
            try swiftTool("GenerateMocks", ["--package", stage.path])
        }
    }
#endif
