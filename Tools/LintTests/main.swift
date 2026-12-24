#if os(macOS)
    import Foundation
    import SwiftParser
    import SwiftSyntax

    final class TestRuleVisitor: SyntaxVisitor {
        let path: String
        let locations: SourceLocationConverter
        var failures = 0
        var insertions: [Int] = []

        init(path: String, tree: SourceFileSyntax) {
            self.path = path
            locations = SourceLocationConverter(fileName: path, tree: tree)
            super.init(viewMode: .sourceAccurate)
        }

        func report(_ node: any SyntaxProtocol, _ message: String) {
            let line = locations.location(for: node.positionAfterSkippingLeadingTrivia).line
            print("\(path):\(line): error: \(message)")
            failures += 1
        }

        override func visit(_ function: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
            if let body = function.body {
                let start = body.leftBrace.trailingTrivia.description + body.statements.leadingTrivia.description
                if !start.hasPrefix("\n\n") || start.hasPrefix("\n\n\n") {
                    if isFixing && start.hasPrefix("\n") && !start.hasPrefix("\n\n") {
                        insertions.append(body.leftBrace.endPositionBeforeTrailingTrivia.utf8Offset)
                    } else {
                        report(function, "Leave one blank line after the opening brace.")
                    }
                }
            }
            guard function.attributes.containsAttribute("Test") else { return .visitChildren }
            let name = function.name.text
            if name.range(of: #"^`given .+, when .+, then .+`$"#, options: .regularExpression) == nil {
                report(function, "Use a backticked given …, when …, then … function name.")
            }
            var parent = function.parent
            while let node = parent {
                if let suite = node.as(StructDeclSyntax.self) {
                    if !suite.attributes.containsAttribute("Suite") || !suite.name.text.hasSuffix("Tests") {
                        report(function, "Use @Suite struct <Subject>Tests.")
                    }
                    return .visitChildren
                }
                parent = node.parent
            }
            report(function, "Move this test into its subject's @Suite.")
            return .visitChildren
        }
    }

    extension AttributeListSyntax {
        func containsAttribute(_ name: String) -> Bool {
            contains { $0.as(AttributeSyntax.self)?.attributeName.trimmedDescription == name }
        }
    }

    let isFixing = CommandLine.arguments.dropFirst().first == "--fix"
    let checksNames = CommandLine.arguments.dropFirst().first == "--names"
    let paths = CommandLine.arguments.dropFirst().filter { $0 != "--fix" && $0 != "--names" }
    let files = try (paths.isEmpty ? ["Tests"] : paths)
        .flatMap { directory in
            try FileManager.default.subpathsOfDirectory(atPath: directory)
                .filter { $0.hasSuffix(".swift") }.sorted().map { directory + "/" + $0 }
        }
    var failures = 0
    for file in files {
        let source = try String(contentsOfFile: file, encoding: .utf8)
        let tree = Parser.parse(source: source)
        let rules = TestRuleVisitor(path: file, tree: tree)
        if checksNames {
            NamingVisitor(report: rules.report).walk(tree)
        } else {
            rules.walk(tree)
        }
        if !rules.insertions.isEmpty {
            var bytes = Array(source.utf8)
            for offset in rules.insertions.reversed() { bytes.insert(10, at: offset) }
            try Data(bytes).write(to: URL(fileURLWithPath: file), options: .atomic)
        }
        failures += rules.failures
    }
    if failures > 0 { exit(1) }
#else
    print("Run LintTests on My Mac.")
#endif
