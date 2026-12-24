/// @mocked
public protocol InMemoryCache<Key, Value>: Sendable {
    associatedtype Key: Hashable & Sendable
    associatedtype Value: Sendable

    func value(for key: Key) async -> Value?
    func insert(_ value: Value, for key: Key) async
    func removeValue(for key: Key) async
    func removeAll() async
}

/// A least recently used cache that stores at most `Capacity` entries.
public actor LRUCache<Key: Hashable & Sendable, Value: Sendable, let capacity: Int>: InMemoryCache {
    private var entries: [Key: Value] = [:]
    // Keys run from least recently used to most recently used.
    private var orderedKeys = UniqueArray<Key>()

    public init() {}

    public func value(for key: Key) -> Value? {
        guard let value = entries[key] else { return nil }
        removeOrderedKey(key)
        orderedKeys.append(key)
        return value
    }

    public func insert(_ value: Value, for key: Key) {
        guard capacity > 0 else { return }
        if entries.updateValue(value, forKey: key) != nil {
            removeOrderedKey(key)
        } else if entries.count > capacity {
            let oldest = orderedKeys.remove(at: 0)
            entries.removeValue(forKey: oldest)
        }
        orderedKeys.append(key)
    }

    public func removeValue(for key: Key) {
        guard entries.removeValue(forKey: key) != nil else { return }
        removeOrderedKey(key)
    }

    private func removeOrderedKey(_ key: Key) {
        for index in 0..<orderedKeys.count where orderedKeys[index] == key {
            orderedKeys.remove(at: index)
            return
        }
    }

    public func removeAll() {
        entries.removeAll()
        orderedKeys.removeAll()
    }
}
