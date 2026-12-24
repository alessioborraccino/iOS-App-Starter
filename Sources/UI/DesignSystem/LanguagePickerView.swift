import SwiftUI

public struct LanguagePickerView<Choice: Hashable & CaseIterable>: View {
    private let label: LocalizedStringResource
    @Binding private var selection: Choice
    private let title: (Choice) -> Text

    public init(_ label: LocalizedStringResource, selection: Binding<Choice>, title: @escaping (Choice) -> Text) {
        self.label = label
        _selection = selection
        self.title = title
    }

    public var body: some View {
        Picker(label, selection: $selection) {
            ForEach(Array(Choice.allCases), id: \.self) { choice in
                title(choice).tag(choice)
            }
        }
        .pickerStyle(.menu)
    }
}
