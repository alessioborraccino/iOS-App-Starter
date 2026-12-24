#if os(macOS)
    import Foundation

    struct Finding: Codable {
        let path: String
        let line: Int
        let rule: String
        let message: String
    }

    final class Audit {
        let root: URL
        let manifest = "Modules/Package.swift"
        var counts: [String: Int] = [:]
        var findings: [Finding] = []
        init(_ root: URL) { self.root = root }

        func report(_ rule: String, _ path: String, _ message: String, _ line: Int = 0) {
            findings.append(Finding(path: path, line: line, rule: rule, message: message))
        }

        func check() throws {
            guard root.child(manifest).exists else {
                report("manifest.missing", manifest, "Expected a Starter app with Modules/Package.swift.")
                return
            }
            let graph: PackageGraph
            do { graph = try PackageGraph.load(root.child("Modules")) } catch {
                report("manifest.invalid", manifest, "SwiftPM could not evaluate the manifest. \(error)")
                return
            }
            let locals = graph.dependencies.flatMap { $0.localPackages ?? [] }.filter { $0.nameForTargetDependencyResolutionOnly == "Starter" }
            if locals.count != 1 || URL(fileURLWithPath: locals[0].path).canonical.path != starter.path {
                report("dependency.starter", manifest, "Point the local Starter dependency at this checkout.")
            }
            let targets = graph.targets.filter { $0.isTest || $0.type == "regular" }
            let names = Set(targets.map(\.name))
            let tests = Set(targets.filter(\.isTest).map(\.name))
            counts["targets"] = targets.count
            counts["testTargets"] = tests.count
            if tests.isEmpty { report("test.missing", manifest, "No test targets declared.") }
            for target in targets {
                let name = target.name
                let directDependencies = Set(target.directDependencies)
                if directDependencies.count != target.directDependencies.count { report("dependency.duplicate", manifest, "Duplicate dependency on \(name).") }
                if target.isTest {
                    let owner = String(name.dropLast(5))
                    if !name.hasSuffix("Tests") || !names.contains(owner) || !directDependencies.contains(owner) {
                        report("test.owner", manifest, "\(name) must depend on its production target.")
                    }
                } else if directDependencies.contains("UITesting") {
                    report("dependency.testing", manifest, "Remove UITesting from \(name).")
                }
            }
            try project(graph.name, tests: tests)
            try sources(targets)
            let lint = try execute([starter.child("Scripts/dev").path, "lint", "--package", "Modules"], in: root)
            if lint.status != 0 {
                let details = (lint.output + lint.diagnostics)
                    .replacingOccurrences(of: #"Another instance of SwiftPM .*?finished execution\.\.\."#, with: "", options: .regularExpression)
                    .replacingOccurrences(of: root.path + "/", with: "").replacingOccurrences(of: starter.path + "/", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                report("test.lint", "Modules", details.isEmpty ? "Test lint or mock freshness check failed." : details)
            }
        }

        func project(_ package: String, tests: Set<String>) throws {
            let app = package.hasSuffix("Modules") ? String(package.dropLast(7)) : package
            let plan = "Modules/\(app).xctestplan"
            var planCounts: [String: Int] = [:]
            for entry in try Plan.read(root.child(plan)).testTargets {
                let name = entry.target.identifier
                planCounts[name, default: 0] += 1
                if entry.target.containerPath != "container:" || entry.target.name != name {
                    report("plan.reference", plan, "Use the package-relative reference for \(name).")
                }
                if entry.isEnabled == false || entry.isParallelizable != true { report("plan.disabled", plan, "Enable \(name) and parallel testing.") }
            }
            for name in tests.union(planCounts.keys) where !tests.contains(name) || planCounts[name] != 1 {
                report("plan.membership", plan, "\(name): expected \(tests.contains(name) ? 1 : 0) entries, found \(planCounts[name,default:0]).")
            }
            for scheme in [app, package + "-Package"] {
                let path = "Modules/.swiftpm/xcode/xcshareddata/xcschemes/\(scheme).xcscheme"
                guard root.child(path).exists else {
                    report("scheme.missing", path, "Missing shared scheme.")
                    continue
                }
                let tree = try XMLDocument(contentsOf: root.child(path))
                let defaults = try tree.nodes(forXPath: "/*/TestAction/TestPlans/TestPlanReference[@default='YES']")
                if defaults.count != 1 || (defaults.first as? XMLElement)?.attribute(forName: "reference")?.stringValue != "container:\(app).xctestplan" {
                    report("scheme.plan", path, "Make \(app).xctestplan the default package-relative test plan.")
                }
                if scheme == app, try tree.nodes(forXPath: "//BuildableReference[@ReferencedContainer='container:../\(app).xcodeproj']").isEmpty {
                    report("scheme.app", path, "Missing app project reference.")
                }
            }
            let workspace = app + ".xcworkspace/contents.xcworkspacedata"
            let locations = try XMLDocument(contentsOf: root.child(workspace)).nodes(forXPath: "//FileRef/@location").compactMap(\.stringValue)
            for item in [app + ".xcodeproj", "Modules"] where !locations.contains("group:" + item) || !root.child(item).hasDirectoryPath {
                report("workspace.reference", workspace, "Missing workspace member \(item).")
            }
        }

        func finish(shouldPrintJSON: Bool) throws {
            do { try check() } catch { report("audit.input", ".", String(describing: error).replacingOccurrences(of: root.path + "/", with: "")) }
            findings.sort { ($0.path, $0.line, $0.rule, $0.message) < ($1.path, $1.line, $1.rule, $1.message) }
            if shouldPrintJSON {
                struct Summary: Encodable {
                    let counts: [String: Int]
                    let findings: [Finding]
                    enum CodingKeys: String, CodingKey {
                        case counts, findings
                        case hasPassed = "passed"
                    }
                    let hasPassed: Bool
                }
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
                let data = try encoder.encode(Summary(counts: counts, findings: findings, hasPassed: findings.isEmpty))
                print(String(decoding: data, as: UTF8.self))
            } else {
                for item in findings { errorLine("\(item.path):\(item.line): [\(item.rule)] \(item.message)") }
                print("Starter audit: \(findings.count) findings. " + counts.sorted { $0.key < $1.key }.map { "\($0.value) \($0.key)" }.joined(separator: ", "))
            }
            if !findings.isEmpty { exit(1) }
        }
    }
#endif
