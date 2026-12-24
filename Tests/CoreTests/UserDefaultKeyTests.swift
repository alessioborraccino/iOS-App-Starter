import Foundation
import Testing

@testable import Core

@Suite struct UserDefaultKeyTests {
    @Test
    func `given an isolated domain, when reading missing, saved and unknown choices, then only valid choices override the default`() throws {

        let domain = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        #expect(defaults[key] == .system)
        defaults[key] = .dark
        #expect(defaults.string(forKey: key.name) == "dark")
        #expect(defaults[key] == .dark)
        defaults.set("invalid", forKey: key.name)
        #expect(defaults[key] == key.defaultValue)
    }
}

extension UserDefaultKeyTests {
    enum Choice: String { case system, dark }
    var key: UserDefaultKey<Choice> { .init("theme", defaultValue: .system) }
}
