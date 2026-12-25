import Foundation

func fail(_ message: String) -> Never {

    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

guard CommandLine.arguments.count == 2 else { fail("Expected the generated app directory.") }
let app = URL(fileURLWithPath: CommandLine.arguments[1])
let claude = try String(contentsOf: app.appendingPathComponent("CLAUDE.md"), encoding: .utf8)
guard claude == "@AGENTS.md\n" else { fail("Claude Code must load the shared project guide.") }
let guide = try String(contentsOf: app.appendingPathComponent("AGENTS.md"), encoding: .utf8)
guard guide.contains("Sample.xcworkspace"), guide.contains("SampleHomeTests"), guide.firstMatch(of: /__[A-Z_]+__/) == nil else {
    fail("Generated guide has missing or unexpanded placeholders.")
}
let links = guide.matches(of: /\]\(([^)]+)\)/)
    .map { match in
        URL(fileURLWithPath: String(match.1).removingPercentEncoding ?? "", relativeTo: app).resolvingSymlinksInPath()
    }
let files = FileManager.default
for link in links where !files.fileExists(atPath: link.path) { fail("Broken guide link: \(link.path)") }
let skills = URL(fileURLWithPath: "Skills").resolvingSymlinksInPath()
let expected = try files.contentsOfDirectory(at: skills, includingPropertiesForKeys: nil)
    .filter { $0.lastPathComponent.hasPrefix("ios-") }.map { $0.appendingPathComponent("SKILL.md").path }
let actual = links.filter { $0.lastPathComponent == "SKILL.md" }.map(\.path)
if Set(actual) != Set(expected) { fail("Guide must link to every Starter skill.") }
