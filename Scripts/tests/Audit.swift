import Foundation

struct Failure: Error, CustomStringConvertible {
    let description: String
    init(_ message: String) { description = message }
}

struct Report: Decodable {
    struct Finding: Decodable { let rule: String }
    let counts: [String: Int]
    let findings: [Finding]
}

let starter = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let audit = starter.appendingPathComponent("Skills/ios-starter-audit/scripts/audit").path
let generator = starter.appendingPathComponent("Skills/ios-app-starter/scripts/starter").path
let repository = starter.appendingPathComponent("Skills/ios-starter-repository/scripts/add-repository").path
let service = starter.appendingPathComponent("Skills/ios-starter-service/scripts/add-service").path

@discardableResult
func run(_ command: [String], status: Int32 = 0, rollback: Bool = false) throws -> Data {

    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = command
    let pipe = Pipe()
    process.standardOutput = pipe
    if rollback { process.standardError = pipe }
    try process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    let text = String(decoding: data, as: UTF8.self)
    let success = rollback ? process.terminationStatus != 0 && text.contains("Starter audit failed") : process.terminationStatus == status
    guard success else { throw Failure("Unexpected result from \(command): \(text)") }
    return data
}

func snapshot(_ root: URL) throws -> [URL: Data] {

    var contents: [URL: Data] = [:]
    for file in try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) {
        if [".build", "xcuserdata"].contains(file.lastPathComponent) { continue }
        if file.hasDirectoryPath { contents.merge(try snapshot(file)) { original, _ in original } } else { contents[file] = try Data(contentsOf: file) }
    }
    return contents
}

@discardableResult
func check(_ app: URL, rules: Set<String> = []) throws -> Data {

    let before = try snapshot(app)
    let data = try run([audit, app.path, "--json"], status: rules.isEmpty ? 0 : 1)
    let report = try JSONDecoder().decode(Report.self, from: data)
    guard Set(report.findings.map(\.rule)) == rules else { throw Failure(String(decoding: data, as: UTF8.self)) }
    guard try before == snapshot(app) else { throw Failure("Audit modified \(app.path)") }
    return data
}

func introduceViolations(_ package: URL) throws {

    let plan = package.appendingPathComponent("Sample.xctestplan")
    let text = try String(contentsOf: plan, encoding: .utf8)
    try text.replacingOccurrences(of: #""parallelizable"\s*:\s*true"#, with: #""parallelizable": false"#, options: .regularExpression)
        .write(to: plan, atomically: true, encoding: .utf8)
    let source = package.appendingPathComponent("Sources/SampleHome")
    try FileManager.default.removeItem(at: source.appendingPathComponent("Scenes/Home/HomePresenter.swift"))
    let violations = [
        "ViolationScreen.swift": """
        import SwiftUI
        struct Card: View {
            var body: some View { Text("URLSession does not count in a string") }
        }
        let transport = URLSession.shared
        """,
        "BadMock.swift": "struct BadMock {}",
        "BrokenService.swift": "protocol BrokenService {}",
        "BrokenRepository.swift": "protocol BrokenRepository {}",
        "Scenes/Home/HomeViewModel.swift": "\n@Injected(\\.productService) private var service: any ProductService\n",
        "Mocks.generated.swift": "// stale\n",
    ]
    for (name, suffix) in violations {
        let path = source.appendingPathComponent(name)
        let original = (try? String(contentsOf: path, encoding: .utf8)) ?? ""
        try (original + suffix).write(to: path, atomically: true, encoding: .utf8)
    }
}

func verifyAudit() throws {

    try check(starter.appendingPathComponent("Example"))
    let work = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: work) }
    let app = work.appendingPathComponent("Audit App")
    try run([generator, "create", "Sample", app.path])
    let package = app.appendingPathComponent("Modules")
    let module = ["--module", "SampleHome"]
    func scene(_ name: String) -> [String] {

        ["swift", "run", "StarterCLI", "generate", "scene", name] + module + ["--package", package.path, "--json"]
    }
    func addRepository(_ name: String) -> [String] {

        [repository, app.path, name] + module + ["--field", "id:Int", "--url", "https://api.example.com/" + name.lowercased()]
    }
    let result = try JSONSerialization.jsonObject(with: run(scene("Summary"))) as? [String: Any]
    guard (result?["files"] as? [Any])?.count == 6 else { throw Failure("Expected six scene files.") }
    try check(app)
    try run(addRepository("Product"))
    let addService = [service, app.path, "Product"] + module
    let before = try snapshot(app)
    try run(addService + ["--dry-run"])
    guard try snapshot(app) == before else { throw Failure("Dry run changed files.") }
    try run(addService)
    let generated = try snapshot(app)
    let report = try JSONDecoder().decode(Report.self, from: check(app))
    guard report.counts["services"] == 1 else { throw Failure("Expected one service.") }
    for (file, data) in generated where before[file] != data {
        if let original = before[file] { try original.write(to: file) } else { try FileManager.default.removeItem(at: file) }
    }
    try run(addService)
    guard try snapshot(app) == generated else { throw Failure("Service generation is not deterministic.") }
    try run(addRepository("Other"))
    try introduceViolations(package)
    let rules: Set<String> = [
        "plan.disabled", "scene.role", "ui.duplicate", "network.transport", "scene.dependency",
        "mock.handwritten", "test.lint", "service.actor", "service.repository", "service.sendable",
        "service.di", "service.tests", "service.mock",
        "repository.sendable", "repository.mock", "repository.tests", "repository.di",
    ]
    guard try check(app, rules: rules) == check(app, rules: rules) else { throw Failure("Diagnostics changed between runs.") }
    let invalid = try snapshot(app)
    for command in [scene("Rejected"), [service, app.path, "Other"] + module, [generator, "add-feature", app.path, "About"], addRepository("Item")] {
        try run(command, rollback: true)
        guard try snapshot(app) == invalid else { throw Failure("Rollback failed for \(command)") }
    }
    print("Pokédex, generated app, repeatable diagnostics and rollback passed.")
}

do { try verifyAudit() } catch {
    FileHandle.standardError.write(Data("\(error)\n".utf8))
    exit(1)
}
