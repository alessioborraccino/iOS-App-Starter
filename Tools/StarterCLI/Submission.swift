#if os(macOS)
    import Foundation

    struct Submission {
        let root: URL
        let app: String
        let isSubmission: Bool
        let verificationScripts = ["verify-release", "VerifyPrivacy.swift"]

        func export(to output: URL) throws {
            let destination = output.resolvingSymlinksInPath()
            let original = root.resolvingSymlinksInPath()
            try require(!output.exists && !destination.path.hasPrefix(original.path + "/"), "Choose a new export directory outside the original app.")
            try output.folder.makeDirectory()
            try require(!output.folder.canonical.child(output.lastPathComponent).path.hasPrefix(root.path + "/"), "Cannot export inside the app.")
            try output.folder.temporary { temp in
                let stage = temp.child("submission")
                for folder in [app, app + ".xcodeproj", app + ".xcworkspace", "Modules", "Configuration"] {
                    try copy(root.child(folder), to: stage.child(folder))
                }
                let project = stage.child("\(app).xcodeproj/project.xcproj")
                try project.write(project.read().replacingOccurrences(of: #"(?m)^ *"DEVELOPMENT_TEAM":.*\n"#, with: "", options: .regularExpression))
                let manifest = stage.child("Modules/Package.swift")
                let text = try manifest.read()
                let dependency = #/\.package\(name: "Starter", path: "(?:[^"\\]|\\.)*"\)/#
                let remaining = text.replacing(dependency, with: "")
                try require(
                    text.matches(of: dependency).count == 1 && remaining.firstMatch(of: /\.package\([^)]*path:/) == nil,
                    "Expected Starter as the only local package dependency."
                )
                try manifest.write(text.replacing(dependency, with: #".package(name: "Starter", path: "../Packages/Starter")"#))
                let package = stage.child("Packages/Starter")
                try libraries(package, manifest: text)
                if isSubmission {
                    try prepareSubmission(stage)
                } else {
                    try development(stage, package: package)
                }
                for script in verificationScripts { try starter.child("Scripts/" + script).copy(to: stage.child("Scripts/" + script)) }
                let audit = isSubmission ? "" : "Packages/Starter/Skills/ios-starter-audit/scripts/audit .\n"
                let verify = stage.child("Scripts/verify")
                try verify.write(
                    assets.child("verify").read().replacingOccurrences(of: "__AUDIT__ .\n", with: audit)
                        .replacingOccurrences(of: "__RELEASE__", with: "Scripts/verify-release").replacingOccurrences(of: "__APP__", with: app)
                )
                try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: verify.path)
                try readme(stage)
                try files.moveItem(at: stage, to: output)
            }
        }

        func copy(_ source: URL, to target: URL) throws {
            try require(!source.isLink, "Cannot export a symbolic link: \(source.path)")
            guard source.hasDirectoryPath else {
                try source.copy(to: target)
                return
            }
            try target.makeDirectory()
            var excludedNames = [".git", ".build", "xcuserdata", "DerivedData", ".DS_Store", "AGENTS.md", "CLAUDE.md"]
            if isSubmission {
                excludedNames += [".agents", ".codex", ".claude", ".cursor", ".cursorrules", "copilot-instructions.md"]
            }
            for item in try source.children() {
                let name = item.lastPathComponent
                if excludedNames.contains(name) || name.hasPrefix(".env") || name.hasSuffix(".p12") || name.hasSuffix(".mobileprovision") { continue }
                try copy(item, to: target.child(name))
            }
        }

        func libraries(_ package: URL, manifest: String) throws {
            var targets = [
                ("Core", #"dependencies: [.product(name: "FactoryKit", package: "Factory")], resources: [.copy("PrivacyInfo.xcprivacy")]"#),
                ("Networking", #"dependencies: ["Core"]"#),
                ("UI", #"dependencies: ["Core", "Networking"], exclude: ["README.md"], resources: [.process("Resources")]"#),
            ]
            var dependencies = [#".package(url: "https://github.com/hmlongco/Factory.git", from: "3.7.1")"#]
            if !isSubmission || manifest.contains("\"AppLogging\"") {
                targets.append(("AppLogging", #"dependencies: ["Core", .product(name: "Logging", package: "swift-log")]"#))
                dependencies.append(#".package(url: "https://github.com/apple/swift-log.git", from: "1.18.0")"#)
            }
            if !isSubmission || manifest.contains("\"UITesting\"") {
                targets.append(("UITesting", #"dependencies: ["UI", .product(name: "SnapshotTesting", package: "swift-snapshot-testing")]"#))
                dependencies.append(#".package(url: "https://github.com/pointfreeco/swift-snapshot-testing.git", from: "1.18.0")"#)
            }
            for (name, _) in targets { try copy(starter.child("Sources/" + name), to: package.child("Sources/" + name)) }
            let products = targets.map { name, _ in ".library(name: \"\(name)\", targets: [\"\(name)\"])" }
            var modules = targets.map { name, options in ".target(name: \"\(name)\", \(options))" }
            if !isSubmission {
                dependencies.append(#".package(url: "https://github.com/swiftlang/swift-syntax", from: "604.0.0")"#)
                let imports = ["SwiftParser", "SwiftSyntax"]
                    .map {
                        ".product(name: \"\($0)\", package: \"swift-syntax\", condition: .when(platforms: [.macOS]))"
                    }
                modules.append(".executableTarget(name: \"StarterCLI\", dependencies: [\(imports.joined(separator: ", "))], path: \"Tools/StarterCLI\")")
            }
            let separator = ",\n        "
            try package.child("Package.swift")
                .write(
                    """
                    // swift-tools-version: 6.4
                    import PackageDescription

                    let package = Package(
                        name: "Starter",
                        platforms: [.iOS(.v27), .macOS(.v27)],
                        products: [
                            \(products.joined(separator:separator))
                        ],
                        dependencies: [
                            \(dependencies.joined(separator:separator))
                        ],
                        targets: [
                            \(modules.joined(separator:separator))
                        ],
                        swiftLanguageModes: [.v6]
                    )

                    """
                )
        }

        func development(_ stage: URL, package: URL) throws {
            for folder in ["Tools", "Templates", "Skills"] { try copy(starter.child(folder), to: package.child(folder)) }
            for name in verificationScripts + ["dev"] { try starter.child("Scripts/" + name).copy(to: package.child("Scripts/" + name)) }
            for folder in [stage, package] { try starter.child(".swift-format").copy(to: folder.child(".swift-format")) }
            try stage.child(".gitignore").write(".build/\nxcuserdata/\n.DS_Store\n")
            for skill in try package.child("Skills").children() where skill.lastPathComponent.hasPrefix("ios-") {
                let name = skill.lastPathComponent
                let header = try skill.child("SKILL.md").read().components(separatedBy: "\n---\n")[0]
                try stage.child(".agents/skills/" + name + "/SKILL.md")
                    .write(
                        """
                        \(header)
                        ---

                        Read and follow [the bundled skill](../../../Packages/Starter/Skills/\(name)/SKILL.md).
                        Use its directory for scripts and assets. Use Packages/Starter in this app as STARTER.

                        """
                    )
            }
            try stage.child("CLAUDE.md").write("@AGENTS.md\n")
            try stage.child("AGENTS.md")
                .write(
                    assets.child("AGENTS.md.in").read()
                        .replacingOccurrences(of: "__APP__", with: app).replacingOccurrences(of: "__STARTER_DIR__", with: "Packages/Starter")
                        .replacingOccurrences(of: "__SKILLS__", with: "Packages/Starter/Skills").replacingOccurrences(of: "__UI_DOC__", with: "Packages/Starter/Sources/UI/README.md")
                )
        }

        func readme(_ stage: URL) throws {
            let file = root.child("README.md")
            var notes = file.exists && !file.isLink ? try file.read() : "# \(app)\n"
            let development = try assets.child("Development.md.in").read()
            // Remove only the bundled instructions. Authors may append notes or disclosures.
            notes =
                notes.replacingOccurrences(of: development.trimmingCharacters(in: .newlines), with: "")
                .trimmingCharacters(in: .newlines) + "\n"
            if !notes.contains("## Reviewer setup") || !notes.contains("iOS App Starter") {
                notes += try "\n" + assets.child("Reviewer.md.in").read().replacingOccurrences(of: "__APP__", with: app)
            }
            if !isSubmission { notes += "\n" + development }
            try stage.child("README.md").write(notes)
        }
    }
#endif
