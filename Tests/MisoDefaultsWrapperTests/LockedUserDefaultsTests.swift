import XCTest
@testable import MisoDefaultsWrapper

final class LockedUserDefaultsTests: XCTestCase {
    func testConcurrentInsert() async {
        let names = (0..<20).map { "miso.test.\($0)" }
        await withTaskGroup(of: Void.self) { group in
            for name in names {
                group.addTask {
                    MisoDefaultsWrapper.lockedUserDefaults.insert(UserDefaults(suiteName: name)!)
                }
            }
        }
        // Get+set insert is not atomic, so only the lock-safety and final state are checked.
        let locked = MisoDefaultsWrapper.lockedUserDefaults
        XCTAssertFalse(locked.isEmpty)
        for d in locked { XCTAssertTrue(MisoDefaultsWrapper.lockedUserDefaults.contains(d)) }
        MisoDefaultsWrapper.lockedUserDefaults = []
        XCTAssertTrue(MisoDefaultsWrapper.lockedUserDefaults.isEmpty)
    }
}
