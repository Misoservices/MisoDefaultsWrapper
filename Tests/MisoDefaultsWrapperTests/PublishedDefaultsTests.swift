import Combine
import XCTest
import MisoDefaultsWrapper

private struct Item: Codable, Equatable {
    var name: String
}

private final class Model {
    @Published var number: Int
    @Published var item: Item

    init(store: UserDefaults?) {
        _number = Published(wrappedValue: 1, key: "number", userDefaults: store)
        _item = Published(wrappedValue: Item(name: "a"), jsonKey: "item", userDefaults: store)
    }
}

private func storedItem(_ store: UserDefaults, _ key: String) -> Item? {
    store.data(forKey: key).flatMap { try? JSONDecoder().decode(Item.self, from: $0) }
}

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
final class PublishedDefaultsTests: XCTestCase {
    private func makeStore() -> (UserDefaults, String) {
        let name = "miso.test.published.\(UUID().uuidString)"
        return (UserDefaults(suiteName: name)!, name)
    }

    private func cleanUp(_ store: UserDefaults, _ name: String) {
        MisoDefaultsWrapper.lockedUserDefaults.remove(store)
        MisoDefaultsWrapper.Cancellables.userDefaults[store] = nil
        store.removePersistentDomain(forName: name)
    }

    func testSavesInitialAndNewValues() {
        let (store, name) = makeStore()
        defer { cleanUp(store, name) }
        let model = Model(store: store)
        XCTAssertEqual(store.object(forKey: "number") as? Int, 1)
        XCTAssertEqual(storedItem(store, "item"), Item(name: "a"))
        model.number = 2
        model.item = Item(name: "b")
        XCTAssertEqual(store.object(forKey: "number") as? Int, 2)
        XCTAssertEqual(storedItem(store, "item"), Item(name: "b"))
        let reloaded = Model(store: store)
        XCTAssertEqual(reloaded.number, 2)
        XCTAssertEqual(reloaded.item, Item(name: "b"))
    }

    func testUnreadableValuesStayUntilAnAssignment() {
        let (store, name) = makeStore()
        defer { cleanUp(store, name) }
        let unreadable = Data(#"{"title":"from a newer version"}"#.utf8)
        store.set("text", forKey: "number")
        store.set(unreadable, forKey: "item")
        let model = Model(store: store)
        XCTAssertEqual(model.number, 1)
        XCTAssertEqual(model.item, Item(name: "a"))
        XCTAssertEqual(store.object(forKey: "number") as? String, "text")
        XCTAssertEqual(store.data(forKey: "item"), unreadable)
        // The default value, assigned by the app, is saved like any other.
        model.number = 1
        model.item = Item(name: "a")
        XCTAssertEqual(store.object(forKey: "number") as? Int, 1)
        XCTAssertEqual(storedItem(store, "item"), Item(name: "a"))
    }

    func testJSONKeyKeepsAStoredValueThatIsNotData() {
        let (store, name) = makeStore()
        defer { cleanUp(store, name) }
        store.set("text", forKey: "item")
        let model = Model(store: store)
        XCTAssertEqual(model.item, Item(name: "a"))
        XCTAssertEqual(store.object(forKey: "item") as? String, "text")
    }

    func testReadableDataIsNotRewrittenAtCreation() {
        let (store, name) = makeStore()
        defer { cleanUp(store, name) }
        let newer = Data(#"{"name":"b", "color":"red"}"#.utf8)
        store.set(newer, forKey: "item")
        let model = Model(store: store)
        XCTAssertEqual(model.item, Item(name: "b"))
        XCTAssertEqual(store.data(forKey: "item"), newer)
    }

    func testFailedEncodingKeepsTheStoredData() {
        let (store, name) = makeStore()
        defer { cleanUp(store, name) }
        final class Ratio {
            @Published var value: Double
            init(store: UserDefaults) {
                _value = Published(wrappedValue: 1, jsonKey: "ratio", userDefaults: store)
            }
        }
        let unreadable = Data("text".utf8)
        store.set(unreadable, forKey: "ratio")
        let ratio = Ratio(store: store)
        ratio.value = .infinity
        XCTAssertEqual(ratio.value, .infinity)
        XCTAssertEqual(store.data(forKey: "ratio"), unreadable)
        ratio.value = 2
        XCTAssertEqual(store.data(forKey: "ratio"), Data("2".utf8))
    }

    func testCancellablesHoldOneSubscriptionPerKey() {
        let (store, name) = makeStore()
        defer { cleanUp(store, name) }
        let model = Model(store: store)
        let cancellables = MisoDefaultsWrapper.Cancellables.userDefaults[store]
        XCTAssertEqual(cancellables.map { Set($0.dict.keys) }, ["number", "item"])
        cancellables?.dict["number"] = nil
        model.number = 5
        XCTAssertEqual(store.object(forKey: "number") as? Int, 1)
    }

    func testLockedStoreIsNotWritten() {
        let (store, name) = makeStore()
        defer { cleanUp(store, name) }
        MisoDefaultsWrapper.lockedUserDefaults.insert(store)
        let model = Model(store: store)
        model.number = 2
        model.item = Item(name: "b")
        XCTAssertNil(store.object(forKey: "number"))
        XCTAssertNil(store.object(forKey: "item"))
    }

    func testNilStorePublishesWithoutSaving() {
        let model = Model(store: nil)
        var seen: [Int] = []
        let subscription = model.$number.sink { seen.append($0) }
        model.number = 2
        XCTAssertEqual(seen, [1, 2])
        subscription.cancel()
    }

    func testStandardStoreInitializers() {
        let key = "miso.test.\(UUID().uuidString)"
        let jsonKey = key + ".json"
        defer {
            MisoDefaultsWrapper.Cancellables.userDefaults[.standard]?.dict[key] = nil
            MisoDefaultsWrapper.Cancellables.userDefaults[.standard]?.dict[jsonKey] = nil
            UserDefaults.standard.removeObject(forKey: key)
            UserDefaults.standard.removeObject(forKey: jsonKey)
        }
        let plain = Published(wrappedValue: 3, key: key)
        let json = Published(wrappedValue: Item(name: "c"), jsonKey: jsonKey)
        XCTAssertEqual(UserDefaults.standard.object(forKey: key) as? Int, 3)
        XCTAssertEqual(storedItem(.standard, jsonKey), Item(name: "c"))
        withExtendedLifetime((plain, json)) {}
    }
}
