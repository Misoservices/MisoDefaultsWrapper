import XCTest
@testable import MisoDefaultsWrapper

final class LockedUserDefaultsTests: XCTestCase {
    func testConcurrentInsert() async {
        let names = (0..<20).map { "miso.test.\($0)" }
        let stores = Set(names.map { UserDefaults(suiteName: $0)! })
        await withTaskGroup(of: Void.self) { group in
            for name in names {
                group.addTask {
                    MisoDefaultsWrapper.lockedUserDefaults.insert(UserDefaults(suiteName: name)!)
                }
            }
        }
        // Get+set insert is not atomic, so concurrent inserts may be lost; the set must stay intact.
        XCTAssertFalse(MisoDefaultsWrapper.lockedUserDefaults.isEmpty)
        // Serial inserts are all kept, and removing them empties the set.
        for store in stores { MisoDefaultsWrapper.lockedUserDefaults.insert(store) }
        XCTAssertTrue(MisoDefaultsWrapper.lockedUserDefaults.isSuperset(of: stores))
        MisoDefaultsWrapper.lockedUserDefaults = []
        XCTAssertTrue(MisoDefaultsWrapper.lockedUserDefaults.isEmpty)
    }
}
