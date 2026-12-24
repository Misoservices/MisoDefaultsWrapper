import XCTest
import MisoDefaultsWrapper

private struct Item: Codable, Equatable {
    var name: String
}

final class DefaultsTests: XCTestCase {
    private func makeStore() -> (UserDefaults, String) {
        let name = "miso.test.defaults.\(UUID().uuidString)"
        return (UserDefaults(suiteName: name)!, name)
    }

    func testKeyReadsDefaultThenSavesOnSet() {
        let (store, name) = makeStore()
        defer { store.removePersistentDomain(forName: name) }
        var value = Defaults(wrappedValue: "a", key: "k", userDefaults: store)
        XCTAssertEqual(value.wrappedValue, "a")
        XCTAssertNil(store.object(forKey: "k"))
        value.wrappedValue = "b"
        XCTAssertEqual(store.string(forKey: "k"), "b")
        XCTAssertEqual(Defaults(wrappedValue: "a", key: "k", userDefaults: store).wrappedValue, "b")
        XCTAssertEqual(Defaults(wrappedValue: 7, key: "k", userDefaults: store).wrappedValue, 7)
    }

    func testJSONKeyRoundTripAndBadData() {
        let (store, name) = makeStore()
        defer { store.removePersistentDomain(forName: name) }
        var value = Defaults(wrappedValue: Item(name: "a"), jsonKey: "k", userDefaults: store)
        XCTAssertNil(store.object(forKey: "k"))
        value.wrappedValue = Item(name: "b")
        XCTAssertEqual(Defaults(wrappedValue: Item(name: "a"), jsonKey: "k", userDefaults: store).wrappedValue,
                       Item(name: "b"))
        store.set(Data("nope".utf8), forKey: "k")
        XCTAssertEqual(Defaults(wrappedValue: Item(name: "a"), jsonKey: "k", userDefaults: store).wrappedValue,
                       Item(name: "a"))
    }

    func testJSONKeySavedNilWinsOverDefault() {
        let (store, name) = makeStore()
        defer { store.removePersistentDomain(forName: name) }
        let fallback: Item? = Item(name: "a")
        var value = Defaults(wrappedValue: fallback, jsonKey: "k", userDefaults: store)
        value.wrappedValue = nil
        XCTAssertNil(Defaults(wrappedValue: fallback, jsonKey: "k", userDefaults: store).wrappedValue)
    }

    func testUnreadableValuesStayUntilAnAssignment() {
        let (store, name) = makeStore()
        defer { store.removePersistentDomain(forName: name) }
        let unreadable = Data(#"{"title":"from a newer version"}"#.utf8)
        store.set("text", forKey: "k")
        store.set(unreadable, forKey: "j")
        var plain = Defaults(wrappedValue: 1, key: "k", userDefaults: store)
        var json = Defaults(wrappedValue: Item(name: "a"), jsonKey: "j", userDefaults: store)
        XCTAssertEqual(plain.wrappedValue, 1)
        XCTAssertEqual(json.wrappedValue, Item(name: "a"))
        XCTAssertEqual(store.object(forKey: "k") as? String, "text")
        XCTAssertEqual(store.data(forKey: "j"), unreadable)
        // The default value, assigned by the app, is saved like any other.
        plain.wrappedValue = 1
        json.wrappedValue = Item(name: "a")
        XCTAssertEqual(store.object(forKey: "k") as? Int, 1)
        XCTAssertEqual(Defaults(wrappedValue: Item(name: "z"), jsonKey: "j", userDefaults: store).wrappedValue,
                       Item(name: "a"))
    }

    func testNilStoreKeepsValueInMemory() {
        var plain = Defaults(wrappedValue: 1, key: "k", userDefaults: nil)
        var json = Defaults(wrappedValue: Item(name: "a"), jsonKey: "k", userDefaults: nil)
        plain.wrappedValue = 2
        json.wrappedValue = Item(name: "b")
        XCTAssertEqual(plain.wrappedValue, 2)
        XCTAssertEqual(json.wrappedValue, Item(name: "b"))
    }

    func testLockedStoreIsNotWritten() {
        let (store, name) = makeStore()
        defer {
            MisoDefaultsWrapper.lockedUserDefaults.remove(store)
            store.removePersistentDomain(forName: name)
        }
        var plain = Defaults(wrappedValue: 1, key: "k", userDefaults: store)
        var json = Defaults(wrappedValue: Item(name: "a"), jsonKey: "j", userDefaults: store)
        MisoDefaultsWrapper.lockedUserDefaults.insert(store)
        plain.wrappedValue = 2
        json.wrappedValue = Item(name: "b")
        XCTAssertNil(store.object(forKey: "k"))
        XCTAssertNil(store.object(forKey: "j"))
        MisoDefaultsWrapper.lockedUserDefaults.remove(store)
        plain.wrappedValue = 3
        XCTAssertEqual(store.integer(forKey: "k"), 3)
    }

    func testStandardStoreInitializers() {
        let key = "miso.test.\(UUID().uuidString)"
        let jsonKey = key + ".json"
        defer {
            UserDefaults.standard.removeObject(forKey: key)
            UserDefaults.standard.removeObject(forKey: jsonKey)
        }
        var plain = Defaults(wrappedValue: 1, key: key)
        var json = Defaults(wrappedValue: Item(name: "a"), jsonKey: jsonKey)
        plain.wrappedValue = 2
        json.wrappedValue = Item(name: "b")
        XCTAssertEqual(UserDefaults.standard.integer(forKey: key), 2)
        XCTAssertEqual(Defaults(wrappedValue: Item(name: "a"), jsonKey: jsonKey).wrappedValue, Item(name: "b"))
    }
}
