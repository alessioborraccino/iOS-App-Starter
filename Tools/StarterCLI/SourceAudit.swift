#if os(macOS)
    import Foundation

    extension Audit {
        typealias FactIndex = [String: Set<String>]

        func sources(_ targets: [PackageGraph.Target]) throws {
            var owners: [String: PackageGraph.Target] = [:]
            var folders: [String: String] = [:]
            for target in targets {
                let name = target.name
                let folder = "Modules/" + (target.isTest ? "Tests/" : "Sources/") + name
                folders[name] = folder
                guard target.usesStandardLayout else {
                    report("target.layout", manifest, "\(name) requires standard SwiftPM source discovery.")
                    continue
                }
                let directory = root.child(folder)
                let excluded = target.exclusions.map { directory.child($0).canonical.path }
                let paths = try directory.swiftFiles()
                    .filter { file in
                        !excluded.contains { file.path == $0 || file.path.hasPrefix($0 + "/") }
                    }
                for file in paths { owners[file.relative(to: root)] = target }
                if paths.isEmpty { report("target.empty", folder, "No Swift sources for \(name).") }
            }
            counts["swiftFiles"] = owners.count
            let library = try starter.child("Sources/UI/Components").swiftFiles().map(\.path)
            let facts = try inspectSources(Array(owners.keys) + library, in: root)
            var components: Set<String> = []
            var modules: [String: FactIndex] = [:]
            var declarations: [String: Set<String>] = [:]
            for fact in facts {
                guard let target = owners[fact.path] else {
                    if fact.kind == "publicView" { components.insert(fact.value) }
                    continue
                }
                modules[target.name, default: [:]][fact.kind, default: []].insert(fact.value)
                if fact.kind == "type" {
                    declarations[fact.path, default: []].insert(fact.value)
                    if fact.path.hasSuffix("/Mocks.generated.swift") {
                        modules[target.name, default: [:]]["generated", default: []].insert(fact.value)
                    }
                }
            }
            let dependencies = Set(folders.keys).union(["Core", "Networking", "UI", "UITesting", "AppLogging"])
            for fact in facts {
                guard let target = owners[fact.path] else { continue }
                checkFact(fact, target: target, dependencies: dependencies, components: components, modules: modules)
            }
            for target in targets {
                guard let folder = folders[target.name] else { continue }
                if target.isTest {
                    if modules[target.name]?["suite"]?.isEmpty != false { report("test.empty", folder, "Expected a Swift Testing suite containing tests.") }
                } else {
                    try scenes(folder, declarations: declarations, suites: modules[target.name + "Tests"]?["suite"] ?? [])
                }
            }
        }

        func checkFact(_ fact: Fact, target: PackageGraph.Target, dependencies: Set<String>, components: Set<String>, modules: [String: FactIndex]) {
            let path = fact.path
            let value = fact.value
            let name = target.name
            func fail(_ rule: String, _ message: String) { report(rule, path, message, fact.line) }
            let generated = path.hasSuffix("/Mocks.generated.swift")
            switch fact.kind {
                case "syntax": fail("swift.syntax", value)
                case "import" where dependencies.contains(value) && value != name && !target.directDependencies.contains(value):
                    fail("dependency.missing", "Declare \(value) directly on \(name).")
                case "conditional" where target.isTest: fail("test.conditional", "Remove conditional compilation from tests.")
                case "type" where !generated && (value.hasSuffix("Mock") || value.hasSuffix("Stub")):
                    fail("mock.handwritten", "Generate \(value) from a marked protocol.")
                default: break
            }
            guard !target.isTest && !generated else { return }
            let isScene = path.contains("/Scenes/") && ["Screen.swift", "Presenter.swift", "ViewModel.swift"].contains(where: path.hasSuffix)
            switch fact.kind {
                case "view" where components.contains(value): fail("ui.duplicate", "Reuse UI.\(value) or give the domain-specific view a distinct name.")
                case "reference" where value == "URLSession": fail("network.transport", "Use Starter Networking or a registered URLDataLoader.")
                case "shared", "reference":
                    guard isScene else { break }
                    let allowsInjection = path.hasSuffix("ViewModel.swift") && !root.child(String(path.dropLast("ViewModel.swift".count)) + "Interactor.swift").exists
                    if fact.kind == "shared" || value == "HTTPRepository" || (value == "Injected" && !allowsInjection) {
                        fail("scene.dependency", "Move \(value) to the interactor or composition layer.")
                    }
                case "mutable": fail("repository.state", "Move mutable state out of \(value).")
                case "repository", "service":
                    let isService = fact.kind == "service"
                    counts[isService ? "services" : "repositories", default: 0] += 1
                    let module = modules[name] ?? [:]
                    if modules[name + "Tests"]?["suite"]?.contains(value + "Tests") != true {
                        fail(fact.kind + ".tests", "Add a nonempty \(value)Tests suite.")
                    }
                    let registration = #"\bDependency\s*<\s*(?:any\s+)?"# + NSRegularExpression.escapedPattern(for: value) + #"\s*>"#
                    if module["sendable"]?.contains(value) != true { fail(fact.kind + ".sendable", "Declare \(value) Sendable.") }
                    if module["generated"]?.contains(value + "Mock") != true { fail(fact.kind + ".mock", "Mark \(value) with /// @mocked and regenerate mocks.") }
                    if isService {
                        if module["serviceActor"]?.contains(value) != true { fail("service.actor", "Implement \(value) with an actor.") }
                        let hasRepository = module["serviceInput", default: []]
                            .contains { input in
                                guard input.hasPrefix(value + ":") else { return false }
                                let type = String(input.dropFirst(value.count + 1))
                                return module["repository", default: []].contains(type.hasPrefix("any ") ? String(type.dropFirst(4)) : type)
                            }
                        if !hasRepository { fail("service.repository", "Inject a domain repository into the \(value) actor.") }
                        if !module["cached", default: []].contains(where: { $0.range(of: "^" + registration + "$", options: .regularExpression) != nil }) {
                            fail("service.di", "Register \(value) using dependency(scope: .cached).")
                        }
                    } else if !module["registration", default: []].contains(where: { $0.range(of: registration, options: .regularExpression) != nil }) {
                        fail("repository.di", "Register \(value) on DIContainer in \(name).")
                    }
                default: break
            }
        }

        func scenes(_ folder: String, declarations: [String: Set<String>], suites: Set<String>) throws {
            let directory = root.child(folder + "/Scenes")
            guard directory.exists else { return }
            for scene in try directory.children() where scene.hasDirectoryPath && !scene.lastPathComponent.hasPrefix(".") {
                counts["scenes", default: 0] += 1
                let name = scene.lastPathComponent
                func hasRole(_ role: String) -> Bool {
                    scene.child(name + role + ".swift").exists
                }

                let model = hasRole("ViewModel")
                let configurator = hasRole("Configurator")
                let isFull = hasRole("Interactor") || hasRole("Presenter") || (configurator && !model)
                var requiredRoles = ["Screen"]
                if model || isFull { requiredRoles.append("ViewModel") }
                if configurator || isFull { requiredRoles.append("Configurator") }
                if isFull { requiredRoles += ["Interactor", "Presenter"] }
                for role in requiredRoles {
                    let subject = name + role
                    let file = scene.child(subject + ".swift").relative(to: root)
                    let types = declarations[file, default: []]
                    if role == "Interactor", types.contains(name + "Interacting"), types.contains("Default" + subject) { continue }
                    if !types.contains(subject) { report("scene.role", file, "Missing \(subject) declaration.") }
                }
                let subject = name + (isFull ? "Interactor" : model ? "ViewModel" : "Screen")
                if !suites.contains(subject + "Tests") { report("scene.tests", folder, "Add a nonempty \(subject)Tests suite.") }
            }
        }
    }
#endif
