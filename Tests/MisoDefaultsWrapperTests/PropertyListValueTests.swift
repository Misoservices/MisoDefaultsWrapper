import Combine
import XCTest
import MisoDefaultsWrapper

private struct Item {
    var name: String
}

private enum Tab: String {
    case home, search
}

/// `key:` with values that `UserDefaults` does not accept: each of these assignments used to end the program.
@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
final class PropertyListValueTests: XCTestCase {
    private final class Model<Value> {
        @Published var value: Value

        init(_ defaultValue: Value, _ store: UserDefaults) {
            _value = Published(wrappedValue: defaultValue, key: "k", userDefaults: store)
        }
    }

    private let suite = "miso.test.plist.\(UUID().uuidString)"
    private lazy var store = UserDefaults(suiteName: suite)!

    override func tearDown() {
        MisoDefaultsWrapper.Cancellables.userDefaults[store] = nil
        store.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    func testNilRemovesTheKey() {
        var value = Defaults<Int?>(wrappedValue: 1, key: "k", userDefaults: store)
        value.wrappedValue = 2
        XCTAssertEqual(store.object(forKey: "k") as? Int, 2)
        value.wrappedValue = nil
        XCTAssertNil(value.wrappedValue)
        XCTAssertNil(store.object(forKey: "k"))
    }

    func testNestedNilRemovesTheKey() {
        var value = Defaults<Int??>(wrappedValue: 1, key: "k", userDefaults: store)
        value.wrappedValue = 2
        XCTAssertEqual(store.object(forKey: "k") as? Int, 2)
        value.wrappedValue = .some(nil)
        XCTAssertNil(store.object(forKey: "k"))
        value.wrappedValue = 3
        XCTAssertEqual(store.object(forKey: "k") as? Int, 3)
        value.wrappedValue = nil
        XCTAssertNil(store.object(forKey: "k"))
    }

    func testPublishedNilRemovesTheKey() {
        let model = Model<String?>(nil, store)
        XCTAssertNil(store.object(forKey: "k"))
        model.value = "a"
        XCTAssertEqual(store.string(forKey: "k"), "a")
        XCTAssertEqual(Model<String?>(nil, store).value, "a")
        let reopened = Model<String?>(nil, store)
        reopened.value = nil
        XCTAssertNil(store.object(forKey: "k"))
    }

    func testPublishedNestedNilRemovesTheKey() {
        let model = Model<String??>(.some(nil), store)
        model.value = "a"
        XCTAssertEqual(store.string(forKey: "k"), "a")
        model.value = .some(nil)
        XCTAssertNil(store.object(forKey: "k"))
    }

    func testURLRoundTrip() throws {
        let urls = try ["https://example.com/a%20b?c=d#e", "mailto:a@example.com", "relative/path"]
            .map { try XCTUnwrap(URL(string: $0)) }
            + [URL(fileURLWithPath: "/tmp/a b.txt"), URL(fileURLWithPath: NSHomeDirectory() + "/a.txt")]
        let fallback = try XCTUnwrap(URL(string: "https://example.com"))
        for url in urls {
            var value = Defaults(wrappedValue: fallback, key: "k", userDefaults: store)
            value.wrappedValue = url
            XCTAssertEqual(store.url(forKey: "k"), url)
            XCTAssertEqual(Defaults(wrappedValue: fallback, key: "k", userDefaults: store).wrappedValue, url)
            XCTAssertEqual(Defaults<URL?>(wrappedValue: nil, key: "k", userDefaults: store).wrappedValue, url)
            XCTAssertEqual(Model(fallback, store).value, url)
        }
        var optional = Defaults<URL?>(wrappedValue: nil, key: "k", userDefaults: store)
        optional.wrappedValue = nil
        XCTAssertNil(store.object(forKey: "k"))
        let model = Model<URL?>(fallback, store)
        model.value = urls[0]
        XCTAssertEqual(store.url(forKey: "k"), urls[0])
    }

    func testStoredValuesThatAreNoURLAreNotReadAsOne() throws {
        let fallback = try XCTUnwrap(URL(string: "https://example.com"))
        let json = try JSONEncoder().encode([fallback])
        for stored: Any in ["https://example.com/other", "text", "", 5, ["/tmp"], json, Data([1, 2])] {
            store.set(stored, forKey: "k")
            XCTAssertEqual(Defaults(wrappedValue: fallback, key: "k", userDefaults: store).wrappedValue, fallback)
            XCTAssertEqual(Model(fallback, store).value, fallback)
            XCTAssertEqual(store.object(forKey: "k") as? NSObject, stored as? NSObject)
        }
    }

    func testStoredURLIsStillReadAsDataOrString() throws {
        store.set(try XCTUnwrap(URL(string: "https://example.com")), forKey: "k")
        XCTAssertFalse(Defaults(wrappedValue: Data(), key: "k", userDefaults: store).wrappedValue.isEmpty)
        store.set(URL(fileURLWithPath: "/tmp/a"), forKey: "k")
        XCTAssertEqual(Defaults(wrappedValue: "", key: "k", userDefaults: store).wrappedValue, "/tmp/a")
    }

    private func checkRefused<Value>(_ first: Value, _ second: Value, line: UInt = #line,
                                     isSecond: (Value) -> Bool) {
        store.removeObject(forKey: "k")
        let model = Model(first, store)
        XCTAssertNil(store.object(forKey: "k"), line: line)
        store.set("before", forKey: "k")
        model.value = second
        XCTAssertTrue(isSecond(model.value), line: line)
        XCTAssertEqual(store.string(forKey: "k"), "before", line: line)
        var value = Defaults(wrappedValue: first, key: "k", userDefaults: store)
        value.wrappedValue = second
        XCTAssertTrue(isSecond(value.wrappedValue), line: line)
        XCTAssertEqual(store.string(forKey: "k"), "before", line: line)
    }

    func testOtherTypesStayInMemory() {
        checkRefused(Item(name: "a"), Item(name: "b")) { $0.name == "b" }
        checkRefused(Item(name: "a"), Optional(Item(name: "b"))) { $0?.name == "b" }
        checkRefused(Tab.home, Tab.search) { $0 == .search }
        checkRefused(UUID(), UUID()) { _ in true }
        checkRefused(Set([1]), Set([2])) { $0 == [2] }
    }

    func testCollectionsAreCheckedInDepth() throws {
        checkRefused([Item(name: "a")], [Item(name: "b")]) { $0[0].name == "b" }
        checkRefused([1, nil], [2, nil] as [Int?]) { $0 == [2, nil] }
        checkRefused([1: "a"], [2: "b"]) { $0 == [2: "b"] }
        let url = try XCTUnwrap(URL(string: "https://example.com"))
        checkRefused([url], [url, url]) { $0.count == 2 }
        checkRefused(["a": [["b": Item(name: "a")]]], ["a": [["b": Item(name: "b")]]]) { $0["a"]?[0]["b"]?.name == "b" }
        var mixed = Defaults<[String: Any]>(wrappedValue: [:], key: "m", userDefaults: store)
        mixed.wrappedValue = ["a": [1, "b"]]
        mixed.wrappedValue = ["a": [1, Item(name: "b")]]
        XCTAssertEqual(store.dictionary(forKey: "m") as NSDictionary?, ["a": [1, "b"]])
    }

    func testPropertyListsAreStillSaved() {
        func check<Value: Equatable>(_ first: Value, _ second: Value, line: UInt = #line) {
            store.removeObject(forKey: "k")
            var value = Defaults(wrappedValue: first, key: "k", userDefaults: store)
            value.wrappedValue = second
            let reopened = Defaults(wrappedValue: first, key: "k", userDefaults: store)
            XCTAssertEqual(reopened.wrappedValue, second, line: line)
            store.removeObject(forKey: "k")
            Model(first, store).value = second
            XCTAssertEqual(Model(first, store).value, second, line: line)
        }
        check("a", "b")
        check(true, false)
        check(Int8(1), 2)
        check(UInt64.min, .max)
        check(1.5, .infinity)
        check(Float(1), 2)
        check(CGFloat(1), 2)
        check(Date(timeIntervalSince1970: 0), .distantFuture)
        check(Data(), Data([1]))
        check([[1]], [[1, 2], []])
        check([1, 2] as [Int?], [3])
        check(["a": ["b": 1]], ["": [:]])
        check(Notification.Name("a"), Notification.Name("b"))
        check(1 as Int?, 2)
    }
}
