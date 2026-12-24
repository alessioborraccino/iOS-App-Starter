#if os(macOS)
    import Foundation

    struct Failure: Error, CustomStringConvertible {
        let description: String
        init(_ message: String) { description = message }
    }

    func require(_ isValid: Bool, _ message: String) throws {
        if !isValid { throw Failure(message) }
    }

    var files: FileManager { .default }
    typealias Object = [String: Any]

    extension URL {
        // SwiftPM and directory enumeration use physical paths, including the /private prefix.
        var canonical: URL {
            guard let resolved = realpath(path, nil) else { return standardizedFileURL }
            defer { free(resolved) }
            return URL(fileURLWithPath: String(cString: resolved))
        }

        func child(_ name: String) -> URL { appendingPathComponent(name) }
        var exists: Bool { files.fileExists(atPath: path) || isLink }
        var isLink: Bool { (try? files.destinationOfSymbolicLink(atPath: path)) != nil }
        var folder: URL { deletingLastPathComponent() }
        func makeDirectory() throws { try files.createDirectory(at: self, withIntermediateDirectories: true) }
        func children() throws -> [URL] {
            try files.contentsOfDirectory(at: self, includingPropertiesForKeys: nil).sorted { $0.path < $1.path }
        }

        func read() throws -> String { try String(contentsOf: self, encoding: .utf8) }
        func write(_ text: String) throws {
            try folder.makeDirectory()
            try text.write(to: self, atomically: true, encoding: .utf8)
        }

        func writeJSON(_ value: Object) throws {
            let data = try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
            try write(String(decoding: data, as: UTF8.self) + "\n")
        }

        func json() throws -> Object {
            guard let value = try JSONSerialization.jsonObject(with: Data(contentsOf: self)) as? Object else { throw Failure("Expected object in \(path)") }
            return value
        }

        func copy(to destination: URL) throws {
            try destination.folder.makeDirectory()
            try files.copyItem(at: self, to: destination)
        }

        func swiftFiles() throws -> [URL] {
            guard exists else { return [] }
            return try children()
                .flatMap { item -> [URL] in
                    if item.hasDirectoryPath && !item.isLink { return try item.swiftFiles() }
                    return item.pathExtension == "swift" ? [item] : []
                }
        }

        func relative(to base: URL) -> String {
            let parts = path.split(separator: "/").map(String.init)
            let origin = base.path.split(separator: "/").map(String.init)
            let shared = zip(parts, origin).prefix { $0 == $1 }.count
            let parents = Array(repeating: "..", count: origin.count - shared)
            return (parents + Array(parts.dropFirst(shared))).joined(separator: "/")
        }

        func temporary<T>(_ body: (URL) throws -> T) throws -> T {
            let directory = child(UUID().uuidString)
            try directory.makeDirectory()
            defer { try? files.removeItem(at: directory) }
            return try body(directory)
        }
    }

    func errorLine(_ message: String) { FileHandle.standardError.write(Data((message + "\n").utf8)) }

    // Capture large SwiftSyntax responses and diagnostics separately without pipe backpressure.
    struct ResultOutput {
        let status: Int32
        let output: String
        let diagnostics: String
    }

    func execute(_ arguments: [String], in directory: URL, input: Data? = nil, shouldStream: Bool = false) throws -> ResultOutput {
        try files.temporaryDirectory.temporary { temp in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = arguments
            // SwiftPM may restore the host SDK after the Bash launcher clears it.
            if arguments.first == "xcodebuild" {
                var environment = ProcessInfo.processInfo.environment
                environment.removeValue(forKey: "SDKROOT")
                process.environment = environment
            }
            process.currentDirectoryURL = directory
            let stdout = temp.child("stdout")
            let stderr = temp.child("stderr")
            if !shouldStream {
                try stdout.write("")
                try stderr.write("")
                process.standardOutput = try FileHandle(forWritingTo: stdout)
                process.standardError = try FileHandle(forWritingTo: stderr)
            }
            if let input {
                let file = temp.child("input")
                try input.write(to: file)
                process.standardInput = try FileHandle(forReadingFrom: file)
            }
            try process.run()
            process.waitUntilExit()
            return try ResultOutput(status: process.terminationStatus, output: shouldStream ? "" : stdout.read(), diagnostics: shouldStream ? "" : stderr.read())
        }
    }

    @discardableResult
    func run(_ arguments: [String], in directory: URL = starter, input: Data? = nil, shouldStream: Bool = false) throws -> String {
        let result = try execute(arguments, in: directory, input: input, shouldStream: shouldStream)
        try require(result.status == 0, "\(arguments.joined(separator:" ")) failed\n\(result.output)\(result.diagnostics)")
        return result.output
    }

    @discardableResult
    func swiftTool(_ name: String, _ arguments: [String], in directory: URL = starter, input: Data? = nil) throws -> String {
        try run(["swift", "run", "--quiet", "--package-path", starter.path, name] + arguments, in: directory, input: input)
    }

    func verifyGeneration(_ root: URL) throws {
        let audit = Audit(root)
        do {
            try audit.check()
            if !audit.findings.isEmpty {
                throw Failure(audit.findings.map { "\($0.path):\($0.line): [\($0.rule)] \($0.message)" }.joined(separator: "\n"))
            }
        } catch {
            throw Failure("Starter audit failed. Rolling back generation.\n\(error)")
        }
    }

    // Restore only generator-owned paths if validation fails.
    func publish(_ changes: [(URL, URL)], app: URL) throws {
        var backups: [(URL, Data?)] = []
        do {
            for (source, target) in changes {
                try require(!target.isLink, "Refusing to edit link \(target.path)")
                let original = target.exists ? try Data(contentsOf: target) : nil
                try target.folder.makeDirectory()
                if original == nil {
                    try files.moveItem(at: source, to: target)
                } else {
                    try Data(contentsOf: source).write(to: target, options: .atomic)
                }
                backups.append((target, original))
            }
            try verifyGeneration(app)
        } catch {
            for (target, data) in backups.reversed() {
                do {
                    if let data { try data.write(to: target, options: .atomic) } else { try files.removeItem(at: target) }
                } catch { errorLine("Rollback failed for \(target.path): \(error)") }
            }
            throw error
        }
    }
#endif
