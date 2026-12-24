import Foundation

/// Define keys next to the feature that owns the preference.
public struct UserDefaultKey<Value: Sendable>: Sendable {
    public let name: String
    public let defaultValue: Value

    public init(_ name: String, defaultValue: Value) {
        self.name = name
        self.defaultValue = defaultValue
    }
}

extension UserDefaults {
    public subscript<Value>(_ key: UserDefaultKey<Value>) -> Value where Value: RawRepresentable, Value.RawValue == String {
        get { string(forKey: key.name).flatMap(Value.init(rawValue:)) ?? key.defaultValue }
        set { set(newValue.rawValue, forKey: key.name) }
    }
}
