import XCTest
@testable import ModemCore

final class DeviceStatusEvidenceTests: XCTestCase {
    func testProtectedPageRequiresBothHTTPStatusAndDeviceMarkup() {
        let markup = "<tr id='gpon_sn_id'></tr><tr id='landns'></tr><input id='disconnectButton1'>"
        func matches(_ code: Int, _ body: String) -> Bool {
            DeviceStatusEvidence.matches(ModemResponse(path: "status_deviceinfo.asp", statusCode: code,
                body: body, receivedAt: Date(), responseCookies: []))
        }
        XCTAssertTrue(matches(200, markup))
        XCTAssertFalse(matches(401, markup))
        XCTAssertFalse(matches(200, "<html></html>"))
    }
}
