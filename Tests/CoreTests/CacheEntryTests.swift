import Foundation
import Testing

@testable import Core

@Suite struct CacheEntryTests {
    @Test
    func `given a cached value, when decoding valid and incomplete data, then identity survives only valid data`() throws {

        let entry = sample
        let bytes = try JSONEncoder().encode(entry)
        let decoded = try JSONDecoder().decode(CacheEntry<String>.self, from: bytes)
        #expect(decoded.id == entry.id)
        #expect(decoded.date == entry.date)
        #expect(decoded.cachedElement == entry.cachedElement)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(CacheEntry<String>.self, from: Data("{}".utf8))
        }
    }
}

extension CacheEntryTests {
    var sample: CacheEntry<String> { .init(cachedElement: "value", date: .distantPast) }
}
