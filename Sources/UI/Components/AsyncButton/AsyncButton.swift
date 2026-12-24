import SwiftUI

public struct AsyncButton<Label: View>: View {
    @State private var isRunning = false
    private let action: @MainActor () async -> Void
    private let label: Label

    public init(action: @escaping @MainActor () async -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }

    public var body: some View {
        Button {
            guard !isRunning else { return }
            isRunning = true
            Task {
                defer { isRunning = false }
                await action()
            }
        } label: {
            label
        }
        .disabled(isRunning)
    }
}

extension AsyncButton where Label == Text {
    public init(_ title: LocalizedStringResource, action: @escaping @MainActor () async -> Void) {
        self.init(action: action) { Text(title) }
    }
}
