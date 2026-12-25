#if os(macOS)
    import Foundation

    let starter = URL(fileURLWithPath: #filePath).folder.folder.folder.canonical
    let assets = starter.child("Skills/ios-app-starter/assets")

    struct ArgumentList {
        var values: [String]
        mutating func hasFlag(_ name: String) -> Bool {
            guard let index = values.firstIndex(of: name) else { return false }
            values.remove(at: index)
            return true
        }

        mutating func option(_ name: String) throws -> String? {
            guard let index = values.firstIndex(of: name) else { return nil }
            values.remove(at: index)
            try require(index < values.count && !values[index].hasPrefix("--"), "Missing value for \(name)")
            return values.remove(at: index)
        }

        mutating func required(_ name: String) throws -> String {
            guard let value = try option(name) else { throw Failure("Expected \(name)") }
            return value
        }

        func positional(_ count: Int) throws -> [String] {
            try require(values.count == count && !values.contains { $0.hasPrefix("--") }, "Invalid arguments.\n" + usage)
            return values
        }
    }

    func identifier(_ value: String) throws -> String {
        try require(value.wholeMatch(of: /[A-Z][A-Za-z0-9]*/) != nil, "Expected UpperCamelCase identifier: \(value)")
        return value
    }

    let usage = """
        Usage: swift run StarterCLI <command>
        generate mocks [--package PATH] [--check]
        generate scene NAME --module MODULE [--package PATH] [--style simple|medium|full|detail] [--dry-run] [--json]
        lint [--package PATH]
        lint tests [--fix] [DIRECTORY ...]
        lint names [DIRECTORY ...]
        create app APP DESTINATION [--bundle-id ID] [--style simple|medium|full]
        generate feature APP_PATH NAME [--style simple|medium|full|detail] [--no-route]
        export APP_PATH OUTPUT [--submission]
        generate repository APP_PATH MODEL --module MODULE --url URL --field name:Type [--list] [--dry-run]
        generate service APP_PATH MODEL --module MODULE [--dry-run]
        audit APP_PATH [--json]
        test-target APP_PATH TARGET
        """

    func dispatch() throws {
        var args = ArgumentList(values: Array(CommandLine.arguments.dropFirst()))
        if args.values.isEmpty || args.values.contains("--help") || args.values.contains("-h") {
            print(usage)
            return
        }
        var command = args.values.removeFirst()
        if command == "lint", args.values.isEmpty || args.values.first == "--package" {
            let package = try args.option("--package").map { URL(fileURLWithPath: $0) }
            _ = try args.positional(0)
            return try lintPackage(package)
        }
        if command == "generate" || command == "lint" {
            try require(!args.values.isEmpty, usage)
            let subject = args.values.removeFirst()
            switch (command, subject) {
                case ("generate", "mocks"):
                    let shouldCheck = args.hasFlag("--check")
                    let package = try args.option("--package").map { URL(fileURLWithPath: $0) }
                    _ = try args.positional(0)
                    return try generateMocks(in: package, shouldCheck: shouldCheck, isVerbose: true)
                case ("generate", "scene"):
                    return try generateScene(args.values, isVerbose: true)
                case ("generate", "feature"), ("generate", "repository"), ("generate", "service"):
                    command = "add-" + subject
                case ("lint", "tests"), ("lint", "names"):
                    let shouldFix = subject == "tests" && args.hasFlag("--fix")
                    return try lint(args.positional(args.values.count), checksNames: subject == "names", isFixing: shouldFix)
                default: throw Failure(usage)
            }
        } else if command == "create", args.values.first == "app" {
            args.values.removeFirst()
        }
        switch command {
            case "add-repository", "add-service": try Domain.generate(command, args)
            case "create", "add-feature", "export": try workspace(command, args)
            case "audit":
                let json = args.hasFlag("--json")
                let root = try URL(fileURLWithPath: args.positional(1)[0]).canonical
                try Audit(root).finish(shouldPrintJSON: json)
            case "test-target":
                let paths = try args.positional(2)
                let root = URL(fileURLWithPath: paths[0]).canonical
                let package = root.child("Modules")
                let file = try Plan.file(in: package)
                let enabledTargets = try Plan.read(file).enabledTargets
                try require(enabledTargets.contains(paths[1]), "Choose an enabled test target: " + enabledTargets.joined(separator: ", "))
                try Audit(root).finish(shouldPrintJSON: false)
                let env = ProcessInfo.processInfo.environment
                let destination = env["DESTINATION"] ?? "platform=iOS Simulator,name=iPhone 18 Pro,OS=27.3"
                let app = file.deletingPathExtension().lastPathComponent
                try run(
                    [
                        "xcodebuild", "-scheme", app + "Modules-Package", "-testPlan", app, "-destination", destination, "-only-testing:" + paths[1],
                        "LM_SKIP_METADATA_EXTRACTION=" + (env["LM_SKIP_METADATA_EXTRACTION"] ?? "YES"), "test",
                    ],
                    in: package,
                    shouldStream: true
                )
            default: throw Failure(usage)
        }
    }

    do { try dispatch() } catch {
        errorLine(String(describing: error))
        exit(1)
    }
#else
    print("Run StarterCLI on My Mac.")
#endif
