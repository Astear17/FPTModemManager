import XCTest
@testable import ModemCore

private actor FakeTransport: ModemTransport {
    var responses: [ModemResponse]
    private(set) var paths: [String] = []
    init(_ responses: [ModemResponse]) { self.responses = responses }
    func get(_ path: String, cookieHeader: String?) async throws -> ModemResponse {
        paths.append(path)
        return responses.removeFirst()
    }
}

final class AuthenticatedSessionTests: XCTestCase {
    private func response(_ path: String, _ status: Int, _ body: String, cookies: [String] = []) -> ModemResponse { ModemResponse(path: path, statusCode: status, body: body, receivedAt: Date(), responseCookies: cookies) }
    private var markers: String { "<tr id='gpon_sn_id'></tr><tr id='landns'></tr><input id='disconnectButton1'>" }

    func testNormalFlowRequiresProtectedDeviceEvidence() async throws {
        let fake = FakeTransport([response("reqLogin", 302, "<script>top.location='index.asp'</script>", cookies: ["SESSIONID=fake"]), response("status_deviceinfo.asp", 200, markers)])
        let session = AuthenticatedSession(client: fake)
        let login = try await session.login(username: "user", password: "pass")
        XCTAssertEqual(login, .normal)
        let protected = try await session.get("status_deviceinfo.asp")
        let verified = await session.verify(protected)
        XCTAssertTrue(verified)
        let status = await session.status
        let paths = await fake.paths
        XCTAssertEqual(status, .authenticated)
        XCTAssertEqual(paths, ["reqLogin", "status_deviceinfo.asp"])
    }

    func testActiveUserDoesNotInvokeTakeoverEndpoint() async throws {
        let fake = FakeTransport([response("reqLogin", 401, "<script>location='login_block.asp'</script>")])
        let session = AuthenticatedSession(client: fake)
        let login = try await session.login(username: "user", password: "pass")
        XCTAssertEqual(login, .activeUserInterstitial)
        let paths = await fake.paths
        let status = await session.status
        XCTAssertEqual(paths, ["reqLogin"])
        XCTAssertEqual(status, .unverified("Another modem administrator is active"))
    }
}
