# Findings

## Phase 1

- The owner supplied the AX3000HV2 facts and endpoint inventory; they are not independently verified against the modem.
- PR #1 was squash-merged into `main` as `ff582bd3b2542a7f68248d2f62e8cd3fb419446e`.

## Phase 2

### Verified by repository/CI design; not verified against a real modem

- Script-only JavaScript assignment parsing, GBK/GB18030 decoding, observed endpoint allowlist, GET-only HTTP client, cookie digest hypothesis, login guard, host-scoped TLS trust, sensitive-key masking, synthetic fixtures, HAR sanitizer, log-tail diff helper, and Diagnostics screen.
- The Phase 2 implementation and its read-only safeguards are subject to the latest CI run for the current PR head. Xcode is unavailable on the Windows development host, so local iOS build verification is not possible here.
- Real modem authentication, cookie behavior, certificate details, and log format remain unverified. Xcode is unavailable on the Windows development host.

## Phase 3 implementation

- CI-verified: shared GET-only transport, safety-aware session state, protected Device Info evidence gate, read-only Dashboard, Devices, Ethernet Ports, Logs, WAN, LAN, Wi-Fi and masked Raw Explorer views, plus synthetic parser/session tests.
- Browser/HAR evidence: the endpoint names and JavaScript variable names used by these views are limited to the previously documented reconnaissance.
- Not verified on a real iPhone: native credential acceptance, modem certificate presentation, cookie/session expiry behavior, live field semantics, and polling performance.
- No modem configuration operation was added; `reqBlockLogin` is not automatically invoked.

## Phase 2.1 – App readiness

### Verified in CI; device verification pending

- First launch asks only for modem username and password. Credentials are stored in Keychain with `WhenUnlockedThisDeviceOnly`; password bundling has been removed from all builds.
- Settings allows credential updates and reset of the modem-specific TLS certificate pin.
- Diagnostics is the active testing tab. Dashboard, Devices, and Logs remain explicitly marked Coming Soon; they have not been implemented ahead of their phases.
- The iOS bundle display name and executable remain `FPTModemManager`; the IPA output is `FPT MM.ipa`, the bundle identifier is `com.astear17.fptmodemmanager`, and deployment target remains iOS 17. The Actions artifact is configured as `FPT MM.ipa`.
- The app target is iPhone-only for this milestone and its root SwiftUI container expands to available space. No fixed aspect ratio was added.
- Explicit TLS certificate approval remains required only when iOS system trust fails. This is mandated by the project's TLS safety requirements and is not part of first-launch credential setup.
- GitHub Actions run [48802798870](https://github.com/Astear17/FPTModemManager/actions/runs/48802798870) passed on commit `0f92af170334952664b3ffcb01f3796035ba1ea6`: 13 Swift tests passed, Xcode 26.6 Release build succeeded, the packaged Info.plist and ZIP integrity checks passed, and artifact `FPT MM.ipa` was uploaded.
- The reported 4:3 rendering and keyboard size could not be visually verified without device access. No iPhone or iPhoneMirror was accessed; that exact UI behavior remains unknown.
