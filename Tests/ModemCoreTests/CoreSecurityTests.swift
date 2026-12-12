import XCTest
import Foundation
@testable import ModemCore

final class CoreSecurityTests: XCTestCase {
    func testParserReadsOnlyScriptsAndPreservesLastAssignmentOrder() {
        let html = "<p>var outside='ignored'</p><script>var text='x=77'; // hidden=1\n/* hidden2=2 */ var a='one; two'; b=\"escaped \\\"quote\\\"\"; var list=[1, 'x;y']; var a='last'; var object={a:1,b:2};</script>"
        let page = JSVariableParser().parse(html, path: "status_deviceinfo.asp")
        XCTAssertEqual(page.variables["a"], "last")
        XCTAssertEqual(page.variables["b"], "escaped \"quote\"")
        XCTAssertEqual(page.variables["outside"], nil)
        XCTAssertEqual(page.variables["x"], nil)
        XCTAssertEqual(page.variables["hidden"], nil)
        XCTAssertEqual(page.variables["object"], "{a:1,b:2}")
        XCTAssertEqual(page.arrays["list"], "[1, 'x;y']")
        XCTAssertEqual(page.variableOrder, ["text", "a", "b", "list", "object"])
    }

    func testParserIndexedRowsAndEmptyValues() {
        let html = "<script>lease_num=3; entry0_ip='10.0.0.2'; entry1_ip='10.0.0.3'; entry2_ip='10.0.0.4'; empty='';</script>"
        let page = JSVariableParser().parse(html, path: "devicetable.asp")
        XCTAssertEqual(page.variables["empty"], "")
        XCTAssertEqual(page.indexedRows(prefix: "entry", fields: ["ip"], countHint: "lease_num").count, 3)
    }

    func testAllowlistRejectsActionAndTraversalPaths() {
        let allowlist = EndpointAllowlist()
        XCTAssertNoThrow(try allowlist.validate("status_deviceinfo.asp"))
        XCTAssertThrowsError(try allowlist.validate("startSpeedTest.asp"))
        XCTAssertThrowsError(try allowlist.validate("../reqLogin"))
        XCTAssertThrowsError(try allowlist.validate("status.asp?x=1"))
        XCTAssertTrue(EndpointAllowlist.paths.contains("getNslookupResult.cgi"))
        XCTAssertFalse(EndpointAllowlist.paths.contains("startSpeedTest.asp"))
        XCTAssertFalse(EndpointAllowlist.paths.contains("getSpeedTestResult.asp"))
        XCTAssertFalse(EndpointAllowlist.paths.contains("more_client_list.asp"))
    }

    func testPublicHTTPRequestIsGETOnlyByAPIContract() throws {
        let request = ModemHTTPRequestFactory.makeRequest(url: URL(string: "https://192.168.1.1/cgi-bin/status.asp")!, cookieHeader: nil)
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertNil(request.httpBody)
    }

    func testClientRejectsNonModemOriginBeforeRequesting() async {
        let client = ModemHTTPClient(baseURL: URL(string: "https://example.invalid")!)
        do {
            _ = try await client.get("login.asp")
            XCTFail("A non-modem origin must be rejected before network access.")
        } catch { }
    }

    func testCookieDigestAndLoginGuard() {
        let header = CookieDigestAuth().cookieHeader(username: "fake-user", password: "fake-password")
        XCTAssertTrue(header.hasPrefix("uid="))
        let cookieParts = header.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
        XCTAssertEqual(cookieParts.map { $0.split(separator: "=").first.map(String.init) ?? "" }, ["uid", "psw"])
        XCTAssertTrue(cookieParts.allSatisfy { part in
            let digest = part.split(separator: "=", maxSplits: 1).last ?? ""
            return digest.count == 64 && digest.allSatisfy { $0.isNumber || "abcdef".contains($0) }
        })
        let suite = "LoginGuardTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var guarder = LoginGuard(defaults: defaults, key: "failed")
        XCTAssertEqual(guarder.begin(), .allowed)
        guarder.recordFailure()
        var nextLaunch = LoginGuard(defaults: defaults, key: "failed")
        XCTAssertEqual(nextLaunch.begin(), .blocked)
        XCTAssertEqual(nextLaunch.begin(explicitConfirmation: true), .allowed)
        var stillFailed = LoginGuard(defaults: defaults, key: "failed")
        XCTAssertEqual(stillFailed.begin(), .blocked)
        nextLaunch.recordSuccess()
        var afterSuccess = LoginGuard(defaults: defaults, key: "failed")
        XCTAssertEqual(afterSuccess.begin(), .allowed)
    }

    func testLoginPageDetectorFixture() throws {
        let url = Bundle.module.url(forResource: "login", withExtension: "html", subdirectory: "Fixtures/pages")!
        XCTAssertTrue(LoginPageDetector.isLoginPage(try String(contentsOf: url, encoding: .utf8)))
    }

    func testSensitiveMaskingAndTLSDERComparison() {
        let keys = SensitiveKeys()
        XCTAssertEqual(keys.mask("fake", for: "wifi_pwd_2g"), "••••••")
        XCTAssertEqual(keys.mask("visible", for: "model_name"), "visible")
        let parsed = JSVariableParser().parse("<script>wifi_pwd_2g='fake-password';</script>", path: "wifi_basic.asp")
        XCTAssertEqual(parsed.variables["wifi_pwd_2g"], "••••••")
        let snapshot = PageSnapshot(path: "wifi_basic.asp", variables: ["wifi_pwd_2g": "fake-password"], rawLength: 20)
        XCTAssertEqual(keys.masked(snapshot).variables["wifi_pwd_2g"], "••••••")
        XCTAssertTrue(CertificateDERPolicy.accepts(systemTrusted: false, presentedDER: Data([1, 2]), pinnedDER: Data([1, 2])))
        XCTAssertFalse(CertificateDERPolicy.accepts(systemTrusted: false, presentedDER: Data([1, 2]), pinnedDER: Data([1, 3])))
        XCTAssertFalse(CertificateDERPolicy.accepts(systemTrusted: true, presentedDER: Data([1, 2]), pinnedDER: Data([1, 3])))
        XCTAssertFalse(CertificateDERPolicy.accepts(systemTrusted: false, presentedDER: Data([1]), pinnedDER: nil))
    }

    func testSensitiveKeysMaskISPIdentifiersButPreserveNetworkAddresses() {
        let keys = SensitiveKeys()
        XCTAssertTrue(keys.isSensitive("pppoe_name"))
        XCTAssertTrue(keys.isSensitive("pppoe_pwd"))
        XCTAssertTrue(keys.isSensitive("ddns_account"))
        XCTAssertTrue(keys.isSensitive("samba_password"))
        XCTAssertFalse(keys.isSensitive("lan_ip"))
        XCTAssertFalse(keys.isSensitive("wan_gateway"))
        XCTAssertFalse(keys.isSensitive("dns1"))
        XCTAssertFalse(keys.isSensitive("dhcpd_pool_count"))
        let snapshot = PageSnapshot(path: "home_wan.asp", variables: ["pppoe_name": "synthetic-isp", "wan_ip": "192.0.2.10", "dns1": "192.0.2.53"], rawLength: 0)
        let masked = keys.masked(snapshot)
        XCTAssertNotEqual(masked.variables["pppoe_name"], "synthetic-isp")
        XCTAssertEqual(masked.variables["wan_ip"], "192.0.2.10")
        XCTAssertEqual(masked.variables["dns1"], "192.0.2.53")
    }

    func testLogAppendAndRotationAreRawAndDeterministic() {
        let append = LogTailDiff.update(previous: ["one", "two"], current: ["one", "two", "three"])
        XCTAssertEqual(append.appendedLines, ["three"])
        XCTAssertFalse(append.didRotateOrTruncate)
        let rotated = LogTailDiff.update(previous: ["old one", "old two"], current: ["new one"])
        XCTAssertEqual(rotated.appendedLines, ["new one"])
        XCTAssertTrue(rotated.didRotateOrTruncate)
        XCTAssertTrue(LogTailDiff.update(previous: ["old"], current: []).didRotateOrTruncate)
    }

    func testSensitivePageDoesNotRetainRawHTMLLengthOrPassword() {
        let page = JSVariableParser().parse("<script>password='fake-password';</script>", path: "tools_admin.asp", sensitive: true)
        XCTAssertEqual(page.rawLength, 0)
        XCTAssertFalse(page.variables.values.contains("fake-password"))
    }

    func testReadOnlyPageProbeKeepsAuthenticationUnverified() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let available = ModemPageProbe(statusCode: 200, receivedAt: date, responseBody: "<script>model_name='fake'</script>")
        let unauthorized = ModemPageProbe(statusCode: 401, receivedAt: date, responseBody: "")
        let loginPage = ModemPageProbe(statusCode: 200, receivedAt: date, responseBody: "<html><head><title>login</title><script src='sha256.js'></script></head><body><form name='configform'></form></body></html>")
        XCTAssertTrue(available.isSuccessful)
        XCTAssertFalse(unauthorized.isSuccessful)
        XCTAssertFalse(loginPage.isSuccessful)
        XCTAssertTrue(loginPage.isLoginPage)
        XCTAssertEqual(available.authentication, .unverified)
        XCTAssertEqual(unauthorized.authentication, .unverified)
        XCTAssertEqual(loginPage.authentication, .unverified)
        XCTAssertEqual(available.receivedAt, date)
    }

    func testPreviousLoginFailureDoesNotBlockManualReadOnlyRefresh() async throws {
        let suite = "ReadOnlyProbeTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var guarder = LoginGuard(defaults: defaults, key: "failed")
        guarder.recordFailure()
        XCTAssertEqual(guarder.begin(), .blocked)

        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let service = ModemPageProbeService(fetchProbe: {
            ModemPageProbe(statusCode: 200, receivedAt: date, responseBody: "<script>model_name='fake'</script>")
        })
        let first = try await service.refresh()
        let second = try await service.refresh()
        XCTAssertTrue(first.isSuccessful)
        XCTAssertTrue(second.isSuccessful)
        XCTAssertEqual(first.authentication, .unverified)
        XCTAssertEqual(second.authentication, .unverified)
    }

    func testGBKDecoder() {
        let bytes = Data([0xC9, 0xE8, 0xB1, 0xB8, 0x2D, 0xBC, 0xD9])
        XCTAssertEqual(GBKDecoder.decode(bytes), "设备-假")
    }

    func testGBKHostnameFixtureDecodesAndParses() throws {
        let url = Bundle.module.url(forResource: "gbk_hostname", withExtension: "html", subdirectory: "Fixtures/pages")!
        let html = GBKDecoder.decode(try Data(contentsOf: url))
        XCTAssertEqual(JSVariableParser().parse(html, path: "wirelessSignal.asp").variables["lanhost0_hostname"], "设备-假")
    }

    func testDashboardHistoryRecordsHTTP401InsteadOfNotChecked() {
        var history = ModemProbeHistory()
        XCTAssertEqual(history.latestAttempt, .neverChecked)
        XCTAssertNil(history.lastSuccessfulResponseAt)
        history.begin()
        XCTAssertEqual(history.latestAttempt, .checking)
        let unauthorized = ModemPageProbe(statusCode: 401, receivedAt: Date(timeIntervalSince1970: 1_700_000_100), responseBody: "")
        history.record(unauthorized)
        XCTAssertEqual(history.latestAttempt, .http(statusCode: 401, isLoginPage: false))
        XCTAssertNil(history.lastSuccessfulResponseAt)
        XCTAssertEqual(history.authentication, .unverified)
    }

    func testDashboardHistoryRetainsLastSuccessAfterHTTPAndTransportFailures() {
        let successTime = Date(timeIntervalSince1970: 1_700_000_000)
        var history = ModemProbeHistory()
        history.begin()
        history.record(ModemPageProbe(statusCode: 200, receivedAt: successTime, responseBody: "<script>model_name='fake'</script>"))
        XCTAssertEqual(history.latestAttempt, .http(statusCode: 200, isLoginPage: false))
        XCTAssertEqual(history.lastSuccessfulResponseAt, successTime)

        history.begin()
        history.record(ModemPageProbe(statusCode: 401, receivedAt: successTime.addingTimeInterval(60), responseBody: ""))
        XCTAssertEqual(history.latestAttempt, .http(statusCode: 401, isLoginPage: false))
        XCTAssertEqual(history.lastSuccessfulResponseAt, successTime)

        history.begin()
        history.recordTransportFailure()
        XCTAssertEqual(history.latestAttempt, .transportFailure)
        XCTAssertEqual(history.lastSuccessfulResponseAt, successTime)
    }

    func testStoredCredentialCandidateDoesNotAuthenticateReadOnlyProbe() {
        var session = SessionState()
        session.setCredentials(username: "synthetic-user", password: "synthetic-password")
        XCTAssertNotNil(session.cookieHeader)
        let request = ModemHTTPRequestFactory.makeRequest(
            url: URL(string: "https://192.168.1.1/cgi-bin/status_deviceinfo.asp")!,
            cookieHeader: nil
        )
        XCTAssertNil(request.value(forHTTPHeaderField: "Cookie"))

        var history = ModemProbeHistory()
        history.record(ModemPageProbe(statusCode: 200, receivedAt: Date(timeIntervalSince1970: 1_700_000_000), responseBody: "<html><title>login</title><script src='sha256.js'></script><form name='configform'></form></html>"))
        XCTAssertEqual(history.latestAttempt, .http(statusCode: 200, isLoginPage: true))
        XCTAssertNil(history.lastSuccessfulResponseAt)
        XCTAssertEqual(history.authentication, .unverified)
    }
}
