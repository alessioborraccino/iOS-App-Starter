#if os(macOS)
    import Foundation
    import SwiftParser
    import SwiftSyntax

    // Extract facts from syntax, excluding comments and string contents.
    struct Fact: Encodable {
        let path: String
        let line: Int
        let kind: String
        let value: String
    }

    final class Inspector: SyntaxVisitor {
        let path: String
        let locations: SourceLocationConverter
        var facts: [Fact] = []

        init(path: String, tree: SourceFileSyntax) {
            self.path = path
            locations = SourceLocationConverter(fileName: path, tree: tree)
            super.init(viewMode: .sourceAccurate)
        }

        func record(_ node: some SyntaxProtocol, _ kind: String, _ value: String) {
            let line = locations.location(for: node.positionAfterSkippingLeadingTrivia).line
            facts.append(Fact(path: path, line: line, kind: kind, value: value))
        }

        override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
            record(node, "import", node.path.first?.name.text ?? "")
            return .skipChildren
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            if path.hasSuffix("Repository.swift"),
                node.inheritanceClause?.inheritedTypes
                    .contains(where: {
                        $0.type.trimmedDescription == "Decodable"
                    }) == true
            {
                for member in node.memberBlock.members {
                    guard let variable = member.decl.as(VariableDeclSyntax.self),
                        variable.bindingSpecifier.text == "let", variable.bindings.count == 1,
                        let binding = variable.bindings.first, let type = binding.typeAnnotation,
                        binding.initializer == nil, binding.accessorBlock == nil
                    else {
                        record(node, "customModel", node.name.text)
                        break
                    }
                    record(variable, "field", "\(node.name.text).\(binding.pattern.trimmedDescription):\(type.type.trimmedDescription)")
                }
            }
            if node.attributes.containsAttribute("Suite"),
                node.memberBlock.members.contains(where: {
                    $0.decl.as(FunctionDeclSyntax.self)?.attributes.containsAttribute("Test") == true
                })
            {
                record(node, "suite", node.name.text)
            }
            if node.inheritanceClause?.inheritedTypes
                .contains(where: {
                    ["View", "SwiftUI.View"].contains($0.type.trimmedDescription)
                }) == true
            {
                record(node, "view", node.name.text)
                if node.modifiers.contains(where: { $0.name.text == "public" }) { record(node, "publicView", node.name.text) }
            }
            if node.name.text.hasPrefix("Remote") && node.name.text.hasSuffix("Repository") {
                for member in node.memberBlock.members {
                    guard let variable = member.decl.as(VariableDeclSyntax.self),
                        variable.bindingSpecifier.text == "var",
                        variable.bindings.contains(where: { $0.accessorBlock == nil })
                    else { continue }
                    record(variable, "mutable", node.name.text)
                }
            }
            return .visitChildren
        }

        override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
            if node.name.text.hasSuffix("Repository") {
                record(node, "repository", node.name.text)
                for member in node.memberBlock.members {
                    if let method = member.decl.as(FunctionDeclSyntax.self), method.name.text == "fetch",
                        method.signature.parameterClause.parameters.isEmpty,
                        let result = method.signature.returnClause?.type
                    {
                        record(method, "fetch", node.name.text + ":" + result.trimmedDescription)
                    }
                }
            }
            if node.name.text.hasSuffix("Service") {
                record(node, "service", node.name.text)
            }
            if node.inheritanceClause?.inheritedTypes.contains(where: { ["Sendable", "Swift.Sendable"].contains($0.type.trimmedDescription) }) == true {
                record(node, "sendable", node.name.text)
            }
            return .visitChildren
        }

        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            for inherited in node.inheritanceClause?.inheritedTypes ?? [] {
                let service = inherited.type.trimmedDescription
                guard service.hasSuffix("Service") else { continue }
                record(node, "serviceActor", service)
                for member in node.memberBlock.members {
                    guard let initializer = member.decl.as(InitializerDeclSyntax.self) else { continue }
                    for parameter in initializer.signature.parameterClause.parameters {
                        let type = parameter.type.trimmedDescription
                        if type.hasSuffix("Repository") { record(parameter, "serviceInput", service + ":" + type) }
                    }
                }
            }
            return .visitChildren
        }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            if node.extendedType.trimmedDescription == "DIContainer" {
                for member in node.memberBlock.members {
                    if let variable = member.decl.as(VariableDeclSyntax.self) {
                        for binding in variable.bindings {
                            if let type = binding.typeAnnotation?.type {
                                record(type, "registration", type.trimmedDescription)
                                if case .getter(let statements) = binding.accessorBlock?.accessors,
                                    statements.contains(where: {
                                        guard let call = $0.item.as(FunctionCallExprSyntax.self),
                                            call.calledExpression.trimmedDescription == "dependency"
                                        else { return false }
                                        return call.arguments.contains {
                                            $0.label?.text == "scope" && $0.expression.trimmedDescription == ".cached"
                                        }
                                    })
                                {
                                    record(type, "cached", type.trimmedDescription)
                                }
                            }
                        }
                    }
                }
            }
            return .visitChildren
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if node.base?.trimmedDescription == "DIContainer", node.declName.baseName.text == "shared" {
                record(node, "shared", "DIContainer.shared")
            }
            return .visitChildren
        }

        override func visit(_ node: IfConfigDeclSyntax) -> SyntaxVisitorContinueKind {
            record(node, "conditional", "#if")
            return .visitChildren
        }

        override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
            if case .identifier(let name) = token.tokenKind {
                if let parent = token.parent,
                    parent.is(StructDeclSyntax.self) || parent.is(ClassDeclSyntax.self)
                        || parent.is(ActorDeclSyntax.self) || parent.is(EnumDeclSyntax.self) || parent.is(ProtocolDeclSyntax.self)
                {
                    record(token, "type", name)
                }
                if ["URLSession", "HTTPRepository", "Dependency", "Injected"].contains(name) {
                    record(token, "reference", name)
                }
            }
            return .visitChildren
        }
    }

    extension AttributeListSyntax {
        func containsAttribute(_ name: String) -> Bool {
            contains { $0.as(AttributeSyntax.self)?.attributeName.trimmedDescription == name }
        }
    }

    let paths = try JSONDecoder().decode([String].self, from: FileHandle.standardInput.readDataToEndOfFile())
    var facts: [Fact] = []
    for path in paths {
        let tree = Parser.parse(source: try String(contentsOfFile: path, encoding: .utf8))
        let inspector = Inspector(path: path, tree: tree)
        if tree.hasError { inspector.record(tree, "syntax", "Cannot parse Swift source") }
        inspector.walk(tree)
        facts += inspector.facts
    }
    FileHandle.standardOutput.write(try JSONEncoder().encode(facts))
#else
    print("Run InspectStarter on My Mac.")
#endif
