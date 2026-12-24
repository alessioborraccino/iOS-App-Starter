import Core
import Testing

@Suite struct InMemoryCacheTests {
    @Test
    func `given a promoted middle entry, when removing its neighbor and refilling, then eviction preserves recency`() async {

        let cache = LRUCache<Int, Int, 4>()
        for key in 1...4 {
            await cache.insert(key, for: key)
        }
        #expect(await cache.value(for: 2) == 2)
        await cache.removeValue(for: 3)
        for key in 5...7 {
            await cache.insert(key, for: key)
        }
        for key in [1, 3, 4] {
            #expect(await cache.value(for: key) == nil)
        }
        for key in [2, 5, 6, 7] {
            #expect(await cache.value(for: key) == key)
        }
    }

    @Test
    func `given a full cache, when inserting after a read, then the least recently used entry is evicted`() async {

        let cache = LRUCache<Int, String, 2>()
        await cache.insert("one", for: 1)
        await cache.insert("two", for: 2)
        #expect(await cache.value(for: 1) == "one")
        await cache.insert("three", for: 3)
        #expect(await cache.value(for: 2) == nil)
        #expect(await cache.value(for: 1) == "one")
        #expect(await cache.value(for: 3) == "three")
    }

    @Test
    func `given a full cache, when replacing an entry, then both keys remain cached`() async {

        let cache = LRUCache<Int, String, 2>()
        await cache.insert("one", for: 1)
        await cache.insert("two", for: 2)
        await cache.insert("updated", for: 1)
        #expect(await cache.value(for: 1) == "updated")
        #expect(await cache.value(for: 2) == "two")
    }

    @Test
    func `given a replaced entry, when inserting a new key, then the replaced entry survives eviction`() async {

        let cache = LRUCache<Int, String, 2>()
        await cache.insert("one", for: 1)
        await cache.insert("two", for: 2)
        await cache.insert("updated", for: 1)
        await cache.insert("three", for: 3)
        #expect(await cache.value(for: 2) == nil)
        #expect(await cache.value(for: 1) == "updated")
        #expect(await cache.value(for: 3) == "three")
    }

    @Test
    func `given a disabled cache, when inserting a value, then nothing is retained`() async {

        let zero = LRUCache<Int, String, 0>()
        let negative = LRUCache<Int, String, -1>()
        await zero.insert("a", for: 1)
        await negative.insert("a", for: 1)
        #expect(await zero.value(for: 1) == nil)
        #expect(await negative.value(for: 1) == nil)
    }

    @Test
    func `given two entries, when removing one and then clearing the cache, then neither remains`() async {

        let cache = LRUCache<Int, Int, 2>()
        await cache.insert(10, for: 1)
        await cache.insert(20, for: 2)
        await cache.removeValue(for: 1)
        #expect(await cache.value(for: 1) == nil)
        #expect(await cache.value(for: 2) == 20)
        await cache.removeAll()
        #expect(await cache.value(for: 2) == nil)
    }

    @Test
    func `given concurrent inserts, when all tasks finish, then the cache retains exactly its capacity`() async {

        let cache = LRUCache<Int, Int, 10>()
        await withTaskGroup(of: Void.self) { group in
            for key in 0..<100 {
                group.addTask { await cache.insert(key, for: key) }
            }
        }
        var retained = 0
        for key in 0..<100 {
            if let value = await cache.value(for: key) {
                #expect(value == key)
                retained += 1
            }
        }
        #expect(retained == 10)
    }
}
