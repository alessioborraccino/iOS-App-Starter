import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct LanguagePickerViewTests {
    @Test
    func `given a selected language, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension LanguagePickerViewTests {
    enum Language: String, CaseIterable {
        case english = "English"
        case italian = "Italiano"
    }

    var sample: some View {
        LanguagePickerView("Language", selection: .constant(Language.italian)) { Text($0.rawValue) }
    }
}
