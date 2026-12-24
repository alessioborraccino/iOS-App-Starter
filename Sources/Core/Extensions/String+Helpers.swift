import Foundation

extension String {
    public var replacingDashesWithSpaces: String { replacingOccurrences(of: "-", with: " ").capitalized }
}
