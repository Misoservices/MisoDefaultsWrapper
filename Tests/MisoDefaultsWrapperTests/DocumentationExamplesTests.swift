import Combine
import MisoDefaultsWrapper
import SwiftUI
import XCTest

/// Compiles and runs each example of the documentation, copied as is, then checks the results it states.
/// When you change an example in a comment or in the documentation catalog, change it here too.
@available(macOS 10.15, iOS 13.0, watchOS 6.0, *)
@available(tvOS, unavailable)
final class DocumentationExamplesTests: XCTestCase {
    private let keys = ["reader.fontSize", "reader.theme", "player.volume", "editor.windowSize", "sync.interval",
                        "draft.text", "library.showsHidden", "navigation.tab", "app.launchCount", "reading.fontSize",
                        "appearance.accent", "appearance.recentColors", "appearance.theme", "appearance.background",
                        "sound.enabled", "sound.volume", "consent.nickname", "game.level"]
    private let suites = ["com.example.notes", "com.example.client", "com.example.timer", "com.example.search"]

    override func setUp() {
        super.setUp()
        removeStoredValues()
    }

    override func tearDown() {
        removeStoredValues()
        super.tearDown()
    }

    private func removeStoredValues() {
        MisoDefaultsWrapper.lockedUserDefaults.remove(.standard)
        for key in keys {
            MisoDefaultsWrapper.Cancellables.userDefaults[.standard]?.dict[key] = nil
            UserDefaults.standard.removeObject(forKey: key)
        }
        for suite in suites {
            UserDefaults.standard.removePersistentDomain(forName: suite)
        }
    }

    func testDefaults() {
        struct ReaderSettings {
            @Defaults(key: "reader.fontSize") var fontSize = 16
            @Defaults(key: "reader.theme") var theme = "light"
        }

        var settings = ReaderSettings()
        settings.fontSize = 20

        let reopened = ReaderSettings()
        print(reopened.fontSize)  // 20, read back from UserDefaults.standard
        print(reopened.theme)     // light, the default value

        XCTAssertEqual(reopened.fontSize, 20)
        XCTAssertEqual(reopened.theme, "light")
    }

    func testDefaultsKey() {
        XCTAssertNil(UserDefaults.standard.object(forKey: "player.volume"))
        struct PlayerSettings {
            @Defaults(key: "player.volume") var volume = 0.8
        }

        var settings = PlayerSettings()
        print(settings.volume)  // 0.8, and nothing is stored yet
        settings.volume = 0.5
        print(UserDefaults.standard.double(forKey: "player.volume"))  // 0.5

        XCTAssertEqual(UserDefaults.standard.double(forKey: "player.volume"), 0.5)
    }

    func testDefaultsKeyUserDefaults() {
        struct NoteSettings {
            @Defaults var sortOrder: String

            init(store: UserDefaults?) {
                _sortOrder = Defaults(wrappedValue: "date", key: "sortOrder", userDefaults: store)
            }
        }

        var settings = NoteSettings(store: UserDefaults(suiteName: "com.example.notes"))
        settings.sortOrder = "title"  // saved in the suite

        var preview = NoteSettings(store: nil)
        preview.sortOrder = "size"    // kept in memory only

        XCTAssertEqual(UserDefaults(suiteName: "com.example.notes")?.string(forKey: "sortOrder"), "title")
        XCTAssertEqual(preview.sortOrder, "size")
    }

    func testDefaultsJSONKey() {
        struct WindowSize: Codable {
            var width: Double
            var height: Double
        }

        struct EditorSettings {
            @Defaults(jsonKey: "editor.windowSize") var windowSize: WindowSize? = nil
        }

        var settings = EditorSettings()
        settings.windowSize = WindowSize(width: 1024, height: 768)

        let reopened = EditorSettings()
        print(reopened.windowSize?.width ?? 0)  // 1024.0

        XCTAssertEqual(reopened.windowSize?.width, 1024)
    }

    func testDefaultsJSONKeyUserDefaults() {
        struct ServerSettings {
            @Defaults var address: URL?

            init(store: UserDefaults?) {
                _address = Defaults(wrappedValue: nil, jsonKey: "server.address", userDefaults: store)
            }
        }

        let store = UserDefaults(suiteName: "com.example.client")
        var settings = ServerSettings(store: store)
        settings.address = URL(string: "https://example.com")

        let reopened = ServerSettings(store: store)
        print(reopened.address?.host ?? "none")  // example.com

        XCTAssertEqual(reopened.address?.host, "example.com")
    }

    func testLockedUserDefaults() {
        struct SyncSettings {
            @Defaults(key: "sync.interval") var interval = 15
        }

        var settings = SyncSettings()
        MisoDefaultsWrapper.lockedUserDefaults.insert(.standard)
        settings.interval = 30  // changed in memory, not saved

        MisoDefaultsWrapper.lockedUserDefaults.remove(.standard)
        settings.interval = 60  // saved

        XCTAssertEqual(UserDefaults.standard.integer(forKey: "sync.interval"), 60)
    }

    func testCancellables() {
        final class DraftModel: ObservableObject {
            @Published(key: "draft.text") var text = ""
        }

        let model = DraftModel()
        model.text = "Hello"  // saved

        MisoDefaultsWrapper.Cancellables.userDefaults[.standard]?.dict["draft.text"] = nil
        model.text = "Hello, world"  // published, no longer saved

        XCTAssertEqual(model.text, "Hello, world")
        XCTAssertEqual(UserDefaults.standard.string(forKey: "draft.text"), "Hello")
    }

    func testPublishedKey() {
        final class LibraryModel: ObservableObject {
            @Published(key: "library.showsHidden") var showsHidden = false
        }

        let model = LibraryModel()
        model.showsHidden = true
        print(UserDefaults.standard.bool(forKey: "library.showsHidden"))  // true

        XCTAssertTrue(UserDefaults.standard.bool(forKey: "library.showsHidden"))
    }

    func testPublishedKeyUserDefaults() {
        final class TimerModel: ObservableObject {
            @Published var minutes: Int

            init(store: UserDefaults?) {
                _minutes = Published(wrappedValue: 25, key: "timer.minutes", userDefaults: store)
            }
        }

        let store = UserDefaults(suiteName: "com.example.timer")
        let model = TimerModel(store: store)
        model.minutes = 50  // published, and saved in the suite

        let preview = TimerModel(store: nil)
        preview.minutes = 5  // published only

        XCTAssertEqual(store?.integer(forKey: "timer.minutes"), 50)
        XCTAssertEqual(preview.minutes, 5)
    }

    func testPublishedJSONKey() {
        enum Tab: String, Codable {
            case home, search, profile
        }

        final class NavigationModel: ObservableObject {
            @Published(jsonKey: "navigation.tab") var tab = Tab.home
        }

        let model = NavigationModel()
        model.tab = .search

        let reopened = NavigationModel()
        print(reopened.tab)  // search

        XCTAssertEqual(reopened.tab, .search)
    }

    func testPublishedJSONKeyUserDefaults() {
        struct Filter: Codable {
            var text = ""
            var favoritesOnly = false
        }

        final class SearchModel: ObservableObject {
            @Published var filter: Filter

            init(store: UserDefaults?) {
                _filter = Published(wrappedValue: Filter(), jsonKey: "search.filter", userDefaults: store)
            }
        }

        let store = UserDefaults(suiteName: "com.example.search")
        let model = SearchModel(store: store)
        model.filter.favoritesOnly = true  // saves the whole filter

        let reopened = SearchModel(store: store)
        print(reopened.filter.favoritesOnly)  // true

        XCTAssertTrue(reopened.filter.favoritesOnly)
    }

    func testLandingPage() {
        struct AppSettings {
            @Defaults(key: "app.launchCount") var launchCount = 0
        }

        var settings = AppSettings()
        settings.launchCount += 1
        print(AppSettings().launchCount)  // 1 after the first launch

        XCTAssertEqual(AppSettings().launchCount, 1)
    }

    @MainActor
    func testPublishedInAView() {
        final class ReadingModel: ObservableObject {
            @Published(key: "reading.fontSize") var fontSize = 16
        }

        struct ReadingView: View {
            @ObservedObject var model: ReadingModel

            var body: some View {
                Stepper("Font size: \(model.fontSize)", value: $model.fontSize, in: 10...40)
            }
        }

        let model = ReadingModel()
        _ = ReadingView(model: model).body
        model.fontSize = 18
        XCTAssertEqual(ReadingModel().fontSize, 18)
    }

    func testChooseBetweenKeyAndJSONKey() {
        enum Theme: String, Codable {
            case light, dark
        }

        struct AppearanceSettings {
            @Defaults(key: "appearance.accent") var accent = "blue"
            @Defaults(key: "appearance.recentColors") var recentColors = ["red", "green"]
            @Defaults(jsonKey: "appearance.theme") var theme = Theme.light
            @Defaults(jsonKey: "appearance.background") var background: URL? = nil
        }

        var settings = AppearanceSettings()
        settings.recentColors.append("orange")
        settings.theme = .dark
        print(AppearanceSettings().recentColors.count)  // 3
        print(AppearanceSettings().theme)               // dark

        XCTAssertEqual(AppearanceSettings().recentColors, ["red", "green", "orange"])
        XCTAssertEqual(AppearanceSettings().theme, .dark)
        XCTAssertNil(AppearanceSettings().background)
        XCTAssertEqual(settings.accent, "blue")
    }

    @MainActor
    func testShowASavedValue() {
        final class SoundModel: ObservableObject {
            @Published(key: "sound.enabled") var isEnabled = true
            @Published(key: "sound.volume") var volume = 0.5
        }

        struct SoundView: View {
            @ObservedObject var model: SoundModel

            var body: some View {
                VStack {
                    Toggle("Sound", isOn: $model.isEnabled)
                    Slider(value: $model.volume, in: 0...1)
                        .disabled(!model.isEnabled)
                }
            }
        }

        let model = SoundModel()
        _ = SoundView(model: model).body
        model.isEnabled = false
        XCTAssertFalse(SoundModel().isEnabled)
    }

    func testDelayTheWrites() {
        struct ConsentSettings {
            @Defaults(key: "consent.nickname") var nickname = "Guest"
        }

        MisoDefaultsWrapper.lockedUserDefaults.insert(.standard)
        var settings = ConsentSettings()
        settings.nickname = "Alex"  // in memory only

        MisoDefaultsWrapper.lockedUserDefaults.remove(.standard)
        settings.nickname = settings.nickname  // set again, to save it

        XCTAssertEqual(UserDefaults.standard.string(forKey: "consent.nickname"), "Alex")
    }

    func testUseAnotherStore() {
        struct GameSettings {
            @Defaults var level: Int

            init(store: UserDefaults? = .standard) {
                _level = Defaults(wrappedValue: 1, key: "game.level", userDefaults: store)
            }
        }

        var testSettings = GameSettings(store: nil)
        testSettings.level = 7
        print(testSettings.level)               // 7
        print(GameSettings(store: nil).level)   // 1

        XCTAssertEqual(testSettings.level, 7)
        XCTAssertEqual(GameSettings(store: nil).level, 1)
        XCTAssertNil(UserDefaults.standard.object(forKey: "game.level"))
    }

    // The behaviors that the documentation states without an example.

    func testLockIsByInstance() {
        let name = "com.example.notes"
        let store = UserDefaults(suiteName: name)!
        let other = UserDefaults(suiteName: name)!
        defer { MisoDefaultsWrapper.lockedUserDefaults.remove(other) }
        MisoDefaultsWrapper.lockedUserDefaults.insert(other)
        var value = Defaults(wrappedValue: 1, key: "count", userDefaults: store)
        value.wrappedValue = 2
        XCTAssertEqual(store.integer(forKey: "count"), 2)
    }

    func testValueThatJSONCannotEncodeStaysInMemory() {
        let store = UserDefaults(suiteName: "com.example.notes")!
        var value = Defaults(wrappedValue: 1.0, jsonKey: "ratio", userDefaults: store)
        value.wrappedValue = 2
        value.wrappedValue = .infinity
        XCTAssertEqual(value.wrappedValue, .infinity)
        XCTAssertEqual(Defaults(wrappedValue: 1.0, jsonKey: "ratio", userDefaults: store).wrappedValue, 2)
    }

    func testPublishedKeepsUnreadableData() {
        let store = UserDefaults(suiteName: "com.example.notes")!
        defer { MisoDefaultsWrapper.Cancellables.userDefaults[store] = nil }
        store.set("text", forKey: "count")
        store.set(Data("text".utf8), forKey: "size")
        let plain = Published(wrappedValue: 7, key: "count", userDefaults: store)
        let json = Published(wrappedValue: [1], jsonKey: "size", userDefaults: store)
        XCTAssertEqual(store.object(forKey: "count") as? String, "text")
        XCTAssertEqual(store.data(forKey: "size"), Data("text".utf8))
        withExtendedLifetime((plain, json)) {}
    }

    func testSecondPublishedOnAKeyReplacesTheFirst() {
        final class Counter: ObservableObject {
            @Published(key: "app.launchCount") var count = 0
        }
        let first = Counter()
        let second = Counter()
        first.count = 1
        XCTAssertEqual(UserDefaults.standard.integer(forKey: "app.launchCount"), 0)
        second.count = 2
        XCTAssertEqual(UserDefaults.standard.integer(forKey: "app.launchCount"), 2)
    }
}
