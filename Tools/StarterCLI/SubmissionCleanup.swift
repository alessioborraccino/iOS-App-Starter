#if os(macOS)
    import Foundation
    import SwiftParser
    import SwiftSyntax

    extension Submission {
        func prepareSubmission(_ stage: URL) throws {
            let sources = stage.child("Packages/Starter/Sources")
            let guide = sources.child("UI/README.md")
            let overview = try guide.read().components(separatedBy: "\n## Verification\n")[0]
            try guide.write(overview + "\n## Verification\n\nRun `Scripts/verify` from the app root.\n")

            for folder in [stage.child("Modules"), sources, stage.child(app)] {
                for file in try folder.swiftFiles() {
                    let source = try file.read()
                    let cleaned = removingGeneratorComments(source, file: file)
                    if cleaned != source { try file.write(cleaned) }
                }
            }
        }

        private func removingGeneratorComments(_ source: String, file: URL) -> String {
            var text = source
            if file.lastPathComponent == "Mocks.generated.swift", let header = mockHeaders.first(where: text.hasPrefix) {
                text = "// Generated mocks." + text.dropFirst(header.count)
            }
            guard text.contains("@mocked") || text.contains("// Feature ") else { return text }
            let markers: Set<String> = [
                "/// @mocked", "// Feature imports", "// Feature properties", "// Feature links",
                "// Feature destinations", "// Feature dependencies", "// Feature targets", "// Feature modules",
            ]
            // Inspect trivia so marker-like lines inside multiline strings remain intact.
            let tree = Parser.parse(source: text)
            let locations = SourceLocationConverter(fileName: file.path, tree: tree)
            var lines = locations.sourceLines
            for token in tree.tokens(viewMode: .sourceAccurate) {
                var position = token.position
                for piece in token.leadingTrivia {
                    switch piece {
                        case .lineComment(let comment), .docLineComment(let comment):
                            if markers.contains(comment.trimmingCharacters(in: .whitespaces)) {
                                let index = locations.location(for: position).line - 1
                                if lines[index].trimmingCharacters(in: .whitespacesAndNewlines) == comment.trimmingCharacters(in: .whitespaces) {
                                    lines[index] = ""
                                }
                            }
                        default: break
                    }
                    position = position.advanced(by: piece.sourceLength.utf8Length)
                }
            }
            return lines.joined()
        }
    }
#endif
