# Findings

## Phase 1

### Verified from supplied material

- The owner supplied the AX3000HV2 facts and endpoint inventory in the project brief; they are not independently verified against the modem.
- EyeRest packages an unsigned app inside an IPA and verifies `CFBundleExecutable` and `CFBundlePackageType` in CI.
- The Phase 1 pull request built successfully on GitHub-hosted macOS with Xcode 26.6. `swift test`, the Release iOS build, Info.plist validation, IPA packaging, and artifact upload all passed in [Actions run 48781845274](https://github.com/Astear17/FPTModemManager/actions/runs/48781845274).

### Inferred or assumed

- `com.astear17.fptmodemmanager` is an assumed bundle identifier based on the EyeRest owner's identifier. It can be changed before the first release.
- The runner's default Xcode is used; the successful run reported Xcode 26.6.
- The app bundle identifier is `com.astear17.fptmodemmanager`.
- The successful run uploaded artifact `fpt-modem-manager-unsigned-5ce5802101481e0140d0c9b7c18d0f8ac50a3f15`.
- PR #1 was independently reviewed and squash-merged into `main` as `ff582bd3b2542a7f68248d2f62e8cd3fb419446e`.

### Not yet verifiable

- No real modem is reachable in this environment. Login, certificate, session, and page behavior remain untested.
- Runtime password loading into Keychain and persistent credential settings are not implemented yet. Phase 2 Diagnostics uses transient credentials for its one-attempt login check.
- Build validation was performed by the GitHub-hosted macOS runner. Xcode is unavailable on the Windows development host.

## Phase 2 (implementation on `codex/phase-2-core`)

### Implemented, not verified against a real modem

- Script-only JavaScript assignment parsing, GBK/GB18030 decoding, an observed-endpoint allowlist, GET-only HTTP client API, cookie digest strategy, login guard, host-scoped TLS trust-on-first-use, sensitive-key masking, synthetic fixtures, HAR sanitizer, log-tail diff helper, and native Diagnostics screen are implemented in source.
- Sensitive-key assignments are masked before they enter a `PageSnapshot`; sensitive pages can omit raw length metadata. The app does not persist HTML response bodies.
- TLS approval and authentication outcomes have not been tested against the owner's modem. The digest algorithm and login-page detection remain inferred from the supplied HAR description.
- The Phase 2 implementation built successfully on GitHub-hosted macOS with Xcode 26.6 in [Actions run 48792424639](https://github.com/Astear17/FPTModemManager/actions/runs/48792424639). All 13 Swift package tests passed, the Release iOS build succeeded, packaged Info.plist checks passed, and the unsigned IPA artifact was uploaded.
- The run uploaded artifact `fpt-modem-manager-unsigned-09ea9a593b46acc5373a98691f234d309b1bfcad`. Xcode is unavailable on the Windows development host, so no local Swift/Xcode run was performed.
