import SwiftUI

public struct SearchField: View {
    private let prompt: Text
    private let clearLabel: Text
    @Binding private var query: String
    @FocusState private var isFocused: Bool

    public init(query: Binding<String>, prompt: Text, clearLabel: Text) {
        _query = query
        self.prompt = prompt
        self.clearLabel = clearLabel
    }

    public var body: some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("", text: $query)
                .accessibilityLabel(prompt)
                .overlay(alignment: .leading) {
                    if query.isEmpty {
                        prompt
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .focused($isFocused)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit { isFocused = false }
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .accessibilityLabel(clearLabel)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, query.isEmpty ? 16 : 4)
        .frame(minHeight: 48)
        .glassEffect(.regular.tint(ColorPalette().surface.opacity(0.25)), in: Capsule())
        .padding(.horizontal, 12)
        .padding(.vertical, Spacing.extraSmall)
    }
}
