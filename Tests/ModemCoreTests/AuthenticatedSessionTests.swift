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

    func testFailedProtectedRequestAllowsExplicitRetryAndReauthentication() async throws {
        let fake = FakeTransport([
            response("reqLogin", 302, "<script>top.location='index.asp'</script>"),
            response("status_deviceinfo.asp", 401, ""),
            response("reqLogin", 302, "<script>top.location='index.asp'</script>"),
            response("status_deviceinfo.asp", 200, markers)
        ])
        let session = AuthenticatedSession(client: fake)
        _ = try await session.login(username: "user", password: "pass")
        let failed = try await session.get("status_deviceinfo.asp")
        XCTAssertEqual(failed.statusCode, 401)
        let failedStatus = await session.status
        XCTAssertEqual(failedStatus, .reauthenticationRequired("The authenticated session is no longer valid"))
        let retry = try await session.login(username: "user", password: "pass")
        XCTAssertEqual(retry, .normal)
        let protected = try await session.get("status_deviceinfo.asp")
        let verified = await session.verify(protected)
        let finalStatus = await session.status
        let paths = await fake.paths
        XCTAssertTrue(verified)
        XCTAssertEqual(finalStatus, .authenticated)
        XCTAssertEqual(paths, ["reqLogin", "status_deviceinfo.asp", "reqLogin", "status_deviceinfo.asp"])
    }

    func testFailedRetryIsRecoverableAndDoesNotCallTakeover() async throws {
        let fake = FakeTransport([response("reqLogin", 302, "<script>top.location='index.asp'</script>"), response("status_deviceinfo.asp", 200, "<html>unexpected</html>"), response("reqLogin", 500, "")])
        let session = AuthenticatedSession(client: fake)
        _ = try await session.login(username: "user", password: "pass")
        let first = try await session.get("status_deviceinfo.asp")
        let firstVerified = await session.verify(first)
        XCTAssertFalse(firstVerified)
        let retry = try await session.login(username: "user", password: "pass")
        XCTAssertEqual(retry, .unverified("Login response was not a verified session"))
        let retryStatus = await session.status
        let paths = await fake.paths
        XCTAssertEqual(retryStatus, .reauthenticationRequired("Login response did not establish a session"))
        XCTAssertFalse(paths.contains("reqBlockLogin"))
    }
}
