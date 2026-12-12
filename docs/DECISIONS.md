# Decisions

## Phase 1

- The app and the local `ModemCore` package share one repository. XcodeGen links the package by local path, while `swift test` validates the package independently.
- Credentials are Keychain-only. Build-time credential injection is prohibited for both public and private repositories; the previous password-resource approach is superseded.
- The build follows the generic iOS device, disabled signing, `Payload/*.app` IPA packaging, and Info.plist validation. It uses the runner's default Xcode.
- No app transport security exception is added until testing shows one is needed.

## Phase 2

- The JavaScript parser scans only `<script>` blocks and never evaluates JavaScript. Sensitive-key assignments are masked before entering a snapshot.
- `ModemHTTPClient` exposes one request operation, `get`, and rejects any host other than `192.168.1.1` and any endpoint outside the observed allowlist.
- The cookie SHA-256 scheme is a replaceable `AuthStrategy` hypothesis. Network failures do not count as failed credentials and do not trigger login retries.
- TLS checks system trust first. If it fails, explicit user approval is required before a host-scoped leaf DER pin is stored in Keychain. Later connections require an exact DER match.
- Synthetic fixtures contain fake values only. `sanitize_har.py` loads response content in memory, redacts before writing, and never writes raw HAR bodies.

## Phase 2.1 – App readiness

- First launch collects only modem username and password. Both are stored in Keychain with `WhenUnlockedThisDeviceOnly`; no bundled credential resource is imported.
- Certificate approval is deliberately not part of first-run setup. It is deferred until the owner explicitly runs Diagnostics and iOS system trust has failed. Explicit TOFU approval remains mandatory for an untrusted modem certificate; silently accepting it would weaken the security model.
- Settings provides credential updates and a host-specific certificate-pin reset. Dashboard, Devices, and Logs remain placeholders; implementing them belongs to later phases.
- The IPA filename and Actions artifact use `FPT MM`; the iOS bundle display name and executable remain `FPTModemManager`, and the bundle identifier remains unchanged.
- The iPhone target is restricted to device family 1 for the current iPhone-first milestone. SwiftUI containers use flexible available space; no fixed 4:3 canvas or device-specific dimensions are introduced.
- Device interaction was not performed as part of this task. iPhoneMirror is not opened without the owner's explicit go-ahead.

## Phase 3 – verified monitoring boundary

- A successful GET of `status_deviceinfo.asp` is treated only as evidence that this page responded. It does not establish authentication, WAN connectivity, or the meaning of any response fields.
- The Dashboard uses a typed read-only page probe with manual refresh. Its latest attempt records checking, HTTP status (including 401), or transport failure independently of the last successful response time. Later failures preserve that time and do not display unverified modem values.
- Diagnostics marks authentication unknown until a sanitized real login exchange establishes an acceptance signal. A returned login page means the session is unverified; it does not prove the password was rejected. The existing digest-cookie strategy remains a documented hypothesis, not a verified production login mechanism.
- A protected HTTP 401 or failed Device Info verification requires reauthentication but is recoverable through an explicit user retry. It must not permanently lock the shared session or couple Diagnostics' temporary session to Overview.

## Phase 3 – read-only diagnostics

- Diagnostics and Dashboard issue only the allowlisted `status_deviceinfo.asp` GET. They do not send login cookies or invoke `LoginGuard`; a persisted local login failure cannot block these probes. Keychain storage is only local configuration, not evidence of modem authentication.
- HTTP 200 and a returned login page leave authentication unverified. A login page makes the device-info data fetch unsuccessful, without classifying credentials as rejected.
- `LoginGuard` remains available only for future, explicitly evidenced credential-submission flows. No automatic login attempt is made by Diagnostics.

## Live website reconnaissance

- The user-approved browser session is the source for the 2026-12-12 page inventory. The native catalog exposes observed page names and information groups; every website action in it is disabled until its request and safety behavior are reviewed.
- The observed login script creates SHA-256 digests for `uid` and `psw` cookies and navigates to `/cgi-bin/reqLogin`. This confirms browser-side construction, but a native authenticated session has not yet been verified. The existing Dashboard and Diagnostics probes remain read-only and unauthenticated.
- Hidden navigation entries are documented as hidden, without probing their endpoints. No configuration form was submitted during reconnaissance.
