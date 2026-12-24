import Core
import SwiftUI
import UI

extension Theme {
    public static let preference = UserDefaultKey("pokedex.settings.theme", defaultValue: Theme.system)
}
