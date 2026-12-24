import SwiftUI

extension LocalizedStringResource {
    package static func bookmarkTitle(isSaved: Bool) -> Self {
        isSaved ? .removeFromHome : .saveToHome
    }
}
