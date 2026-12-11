# Findings

## Phase 1

### Verified from supplied material

- The owner supplied the AX3000HV2 facts and endpoint inventory in the project brief; they are not independently verified against the modem.
- EyeRest packages an unsigned app inside an IPA and verifies `CFBundleExecutable` and `CFBundlePackageType` in CI.

### Inferred or assumed

- `com.astear17.fptmodemmanager` is an assumed bundle identifier based on the EyeRest owner's identifier. It can be changed before the first release.
- The default GitHub-hosted macOS runner has a usable stable Xcode. CI prints its actual version.

### Not yet verifiable

- iOS compilation, tests, and IPA structure require a macOS CI run.
- No real modem is reachable in this environment. Login, certificate, session, and page behavior remain untested.
