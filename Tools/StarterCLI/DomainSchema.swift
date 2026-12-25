#if os(macOS)
    import Foundation

    extension Domain {
        // These literals are valid in both Swift constructors and JSON fixtures.
        func fixture(_ fields: [String], isList: Bool) throws -> [String: String] {
            let samples = ["Int": "1", "Double": "1.5", "Bool": "true", "String": "\"Sample\""]
            var keys: Set<String> = []
            var arguments: [String] = []
            var jsonFields: [String] = []
            var declarations: [String] = []
            try require(!fields.isEmpty, "Expected at least one --field name:Type.")
            for field in fields {
                guard let match = field.wholeMatch(of: /([a-z][A-Za-z0-9_]*):([A-Za-z]+)(\??)/),
                    keys.insert(String(match.1)).inserted, let value = samples[String(match.2)]
                else {
                    throw Failure("Expected unique name:Type fields with String, Bool, Int or Double, optionally followed by ?. Invalid field: \(field)")
                }
                arguments.append("\(match.1): \(value)")
                jsonFields.append("\"\(match.1)\":\(value)")
                declarations.append("    let \(match.1): \(match.2)\(match.3)")
            }

            func result(_ item: String) -> String { isList ? "[" + item + "]" : item }
            return [
                "MODULE": module, "MODEL": model, "KEY": model.lowerCamel, "RESULT": result(model),
                "JSON": result("{" + jsonFields.joined(separator: ",") + "}"), "FIELDS": declarations.joined(separator: "\n"),
                "EXPECTEDNAME": isList ? "expectedItems" : "expectedItem",
                "EXPECTED": result(model + "(" + arguments.joined(separator: ", ") + ")"),
            ]
        }

        func repositoryValues(_ address: String, fields: [String], isList: Bool) throws -> [String: String] {
            let reservedNames = ["Self", "Any", "String", "Int", "Double", "Bool", "HTTPRepository", "DIContainer", "Dependency"]
            try require(!reservedNames.contains(model), "Choose a domain-specific model name.")
            guard let match = address.wholeMatch(of: #/https://([a-z0-9.-]+)(/[A-Za-z0-9./_~-]*)/#),
                match.1.split(separator: ".", omittingEmptySubsequences: false).allSatisfy({ $0.wholeMatch(of: /[a-z0-9](?:[a-z0-9-]*[a-z0-9])?/) != nil }),
                !match.2.split(separator: "/").contains(where: { $0 == "." || $0 == ".." })
            else {
                throw Failure("Use a static HTTPS URL without credentials, query, port or fragment.")
            }
            let declaration = #"\b(?:struct|class|enum|actor|typealias|protocol)\s+"# + model + #"(?:Repository)?\b"#
            for file in try source.swiftFiles() {
                try require(file.read().range(of: declaration, options: .regularExpression) == nil, "Existing model or repository in " + file.path)
            }
            var values = try fixture(fields, isList: isList)
            values["HOST"] = String(match.1)
            values["PATH"] = String(match.2)
            return values
        }

        func serviceValues() throws -> [String: String] {
            let contract = model + "Repository"
            let path = source.child(contract + ".swift")
            try require(path.exists, "Generate \(contract).swift in \(module) first.")
            let facts = try inspectSources(source.swiftFiles().map(\.path), in: source)
            let types = Set(facts.filter { $0.kind == "type" }.map(\.value))
            try require(types.isDisjoint(with: [model + "Service", "Default" + model + "Service"]), "Service already exists.")
            try require(types.contains(contract + "Mock"), "Generate the repository mock first.")
            var fields: [String] = []
            var results: [String] = []
            for fact in facts where fact.path == path.path {
                switch fact.kind {
                    case "customModel" where fact.value == model: throw Failure("Custom models require adapting the service test template.")
                    case "field" where fact.value.hasPrefix(model + "."): fields.append(String(fact.value.dropFirst(model.count + 1)))
                    case "fetch" where fact.value.hasPrefix(contract + ":"): results.append(String(fact.value.dropFirst(contract.count + 1)))
                    default: break
                }
            }
            try require(results == [model] || results == ["[\(model)]"], "Expected \(contract).fetch() returning \(model) or [\(model)].")
            return try fixture(fields, isList: results != [model])
        }

        // Only rewrite the literal arrays produced by current and legacy Starter templates.
        func addingDependencies(_ original: String) throws -> String {
            var text = original
            let key = original.matches(of: /static let (\w+) = Self\(rawValue: "(\w+)"\)/).first { $0.2 == module }?.1
            for test in [false, true] {
                let name = test ? module + "Tests" : module
                let kind = test ? "testTarget" : "target"
                var owner = "name:\\s*\"\(name)\""
                if let key { owner = (test ? "for" : "name") + ":\\s*\\." + key }
                let start = "\\.\(kind)\\(\\s*" + owner
                if test && key != nil {
                    text = text.replacingOccurrences(of: "(" + start + ")\\s*\\)", with: "$1, dependencies: [])", options: .regularExpression)
                }
                let pattern = try NSRegularExpression(pattern: start + #",\s*dependencies:\s*\[([^\[\]]*)\]"#)
                let matches = pattern.matches(in: text, range: NSRange(text.startIndex..., in: text))
                guard matches.count == 1, let range = Range(matches[0].range(at: 1), in: text) else {
                    throw Failure("Expected a single literal dependencies array for \(name).")
                }
                var dependencies = String(text[range])
                try require(!dependencies.contains("/"), "Review commented dependencies in \(name) manually.")
                for product in ["Core", "Networking"] {
                    let alias = product.lowercased()
                    let literal = ".product(name: \"\(product)\", package: \"Starter\")"
                    var dependency = literal
                    if text.contains("static let \(alias) = Self" + literal) { dependency = "." + alias } else if text.contains("let \(alias) = Target.Dependency" + literal) { dependency = alias }
                    if dependencies.contains(literal) || dependencies.split(separator: ",").contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines) == dependency }) { continue }
                    dependencies = dependencies.trimmingCharacters(in: .whitespacesAndNewlines)
                    if dependencies.hasSuffix(",") { dependencies.removeLast() }
                    dependencies += (dependencies.isEmpty ? "" : ", ") + dependency
                }
                text.replaceSubrange(range, with: dependencies)
            }
            return text
        }
    }
#endif
