# Findings

## Phase 1

- The owner supplied the AX3000HV2 facts and endpoint inventory; they are not independently verified against the modem.
- PR #1 was squash-merged into `main` as `ff582bd3b2542a7f68248d2f62e8cd3fb419446e`.

## Phase 2

### Implemented, not verified against a real modem

- Script-only JavaScript assignment parsing, GBK/GB18030 decoding, observed endpoint allowlist, GET-only HTTP client, cookie digest hypothesis, login guard, host-scoped TLS trust, sensitive-key masking, synthetic fixtures, HAR sanitizer, log-tail diff helper, and Diagnostics screen.
- The Phase 2 implementation passed 13 Swift tests and produced an unsigned IPA in GitHub Actions run 48793451659.
- Real modem authentication, cookie behavior, certificate details, and log format remain unverified. Xcode is unavailable on the Windows development host.

## Phase 2.1 – App readiness

### Implemented in source; CI/device verification pending

- First launch now asks only for modem username and password. The credentials are stored in Keychain with device-only accessibility. A non-empty bundled password file is imported into Keychain once.
- Settings allows credential updates and reset of the modem-specific TLS certificate pin.
- Diagnostics is the active testing tab. Dashboard, Devices, and Logs remain explicitly marked Coming Soon; they have not been implemented ahead of their phases.
- The iOS display name and IPA output are `FPT MM` and `FPT MM.ipa`; the executable remains `FPTModemManager`, bundle identifier remains `com.astear17.fptmodemmanager`, and deployment target remains iOS 17. The Actions artifact is configured as `FPT MM.ipa`.
- The app target is iPhone-only for this milestone and its root SwiftUI container expands to available space. No fixed aspect ratio was added.
- Explicit TLS certificate approval remains required only when iOS system trust fails. This is mandated by the project's TLS safety requirements and is not part of first-launch credential setup.
- No device UI test was performed because the owner was using the device. iPhoneMirror was not opened or controlled.
