import XCTest
@testable import ModemCore

final class DeviceStatusEvidenceTests: XCTestCase {
    func testDeviceInfoParserReadsOnlyExpectedFields() {
        let response = ModemResponse(path: "status_deviceinfo.asp", statusCode: 200, body: "<script>model_name='FakeModel'; serial_number='FAKE'; gpon_sn='GPON'; up_time='1d'; cpu_usage='10';</script>", receivedAt: Date(), responseCookies: [])
        XCTAssertEqual(DeviceInfoParser.parse(response), DeviceInfo(model: "FakeModel", serialNumber: "FAKE", gponSerial: "GPON", uptime: "1d", cpuUsage: "10"))
    }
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
