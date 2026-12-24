#if os(macOS)
    import Foundation
    import SwiftSyntax

    final class NamingVisitor: SyntaxVisitor {
        private let report: (any SyntaxProtocol, String) -> Void

        init(report: @escaping (any SyntaxProtocol, String) -> Void) {
            self.report = report
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: PatternBindingSyntax) -> SyntaxVisitorContinueKind {
            if let token = node.pattern.as(IdentifierPatternSyntax.self)?.identifier {
                check(token, type: node.typeAnnotation?.type, value: node.initializer?.value)
            }
            return .visitChildren
        }

        override func visit(_ node: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
            check(node.secondName ?? node.firstName, type: node.type)
            return .visitChildren
        }

        override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
            if case .identifier = node.name.tokenKind, !node.name.text.contains(" ") {
                check(node.name, type: node.signature.returnClause?.type.trimmedDescription == "Bool" ? node.signature.returnClause?.type : nil)
            }
            return .visitChildren
        }

        private func check(_ token: TokenSyntax, type: TypeSyntax?, value: ExprSyntax? = nil) {
            let name = token.text.trimmingCharacters(in: CharacterSet(charactersIn: "`_"))
            guard !name.isEmpty else { return }
            checkAcronyms(token)
            let annotation = type?.as(OptionalTypeSyntax.self)?.wrappedType ?? type
            let spelling = annotation?.trimmedDescription ?? ""
            let isNegated = value?.as(PrefixOperatorExprSyntax.self)?.operator.text == "!"
            let constructor = value?.as(FunctionCallExprSyntax.self)?.calledExpression.trimmedDescription ?? ""
            let operators = value?.as(SequenceExprSyntax.self)?.elements.compactMap { $0.as(BinaryOperatorExprSyntax.self)?.operator.text } ?? []
            let isComparison =
                operators.contains { ["==", "!=", "<", ">", ">=", "<=", "&&", "||"].contains($0) }
                && value?.as(SequenceExprSyntax.self)?.elements.contains { $0.is(UnresolvedTernaryExprSyntax.self) } != true
            if ["Bool", "Swift.Bool", "Binding<Bool>"].contains(spelling)
                || (type == nil && (value?.is(BooleanLiteralExprSyntax.self) == true || isNegated || isComparison || constructor.hasSuffix(".contains")))
            {
                let predicate =
                    #"^(is|has|have|had|was|were|can|could|will|would|should|did|does|do|must|needs|uses|allows|supports|shows|hides|contains|matches|checks|includes|requires|prefers|accepts|returns|wants|provides|exists|succeeds|fails)([A-Z0-9]|$)"#
                if name.range(of: predicate, options: .regularExpression) == nil && !name.hasSuffix("Failed") {
                    report(token, "Boolean '\(name)' should read as a predicate, such as isVisible or hasItems.")
                }
            }

            let generic = annotation?.as(IdentifierTypeSyntax.self)?.name.text ?? ""
            let collections = ["Array", "Set", "Dictionary", "ContiguousArray"]
            let isDictionary =
                annotation?.is(DictionaryTypeSyntax.self) == true || generic == "Dictionary"
                || (type == nil && (value?.is(DictionaryExprSyntax.self) == true || constructor == "Dictionary"))
            let isCollection =
                isDictionary || annotation?.is(ArrayTypeSyntax.self) == true || collections.contains(generic)
                || (type == nil
                    && (value?.is(ArrayExprSyntax.self) == true || collections.contains(constructor.components(separatedBy: "<")[0]) || constructor.hasSuffix(".filter")
                        || constructor.hasSuffix(".compactMap")))
            guard isCollection else { return }
            if isDictionary && ["body", "query"].contains(name) { return }
            let noun = name.replacingOccurrences(of: #"By[A-Z].*$"#, with: "", options: .regularExpression)
            if !isPlural(noun) && !isInvariant(noun) {
                report(token, "Use a plural collection name for '\(name)', such as items or itemsByID.")
            }
        }

        private func isInvariant(_ name: String) -> Bool {
            ["criteria", "data", "pokemon", "species", "series"].contains(where: name.lowercased().hasSuffix)
        }

        private func isPlural(_ name: String) -> Bool {
            let word = name.lowercased()
            if ["people", "children", "indices", "vertices"].contains(where: word.hasSuffix) { return true }
            return name.hasSuffix("s") && !["ss", "us", "is", "ness", "news"].contains(where: word.hasSuffix)
        }

        private func checkAcronyms(_ token: TokenSyntax) {
            if token.text.range(of: #"(Url|Id|Ids|Http|Https|Json|Api)([A-Z0-9]|$)"#, options: .regularExpression) != nil {
                report(token, "Capitalize embedded acronyms in '\(token.text)', such as URL or ID.")
            }
        }

        private func checkType(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
            checkAcronyms(token)
            let name = token.text
            if isPlural(name) && !name.hasSuffix("Tests") && !name.hasSuffix("Keys") && !isInvariant(name) {
                report(token, "Use a singular type name for '\(name)'.")
            }
            return .visitChildren
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind { checkType(node.name) }
        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind { checkType(node.name) }
        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind { checkType(node.name) }
        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind { checkType(node.name) }
        override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind { checkType(node.name) }
        override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind { checkType(node.name) }
    }
#endif
