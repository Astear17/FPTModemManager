import XCTest
@testable import ModemCore

final class FoundationTests: XCTestCase {
    func testPackageLoads() {
        XCTAssertEqual(ModemCore.profile, "fpt-ax3000hv2")
    }
}
