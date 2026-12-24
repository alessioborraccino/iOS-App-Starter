import SwiftUI

public enum Theme: String, CaseIterable, Sendable {
    case system, light, dark

    var scheme: ColorScheme? {
        switch self {
            case .system: nil
            case .light: .light
            case .dark: .dark
        }
    }
}
