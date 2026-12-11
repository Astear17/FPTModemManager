# Findings

## Phase 1

### Verified from supplied material

- The owner supplied the AX3000HV2 facts and endpoint inventory in the project brief; they are not independently verified against the modem.
- EyeRest packages an unsigned app inside an IPA and verifies `CFBundleExecutable` and `CFBundlePackageType` in CI.
- The Phase 1 pull request built successfully on GitHub-hosted macOS with Xcode 26.6. `swift test`, the Release iOS build, Info.plist validation, IPA packaging, and artifact upload all passed in [Actions run 48776424955](https://github.com/Astear17/FPTModemManager/actions/runs/48776424955).

### Inferred or assumed

- `com.astear17.fptmodemmanager` is an assumed bundle identifier based on the EyeRest owner's identifier. It can be changed before the first release.
- The runner's default Xcode is used; the successful run reported Xcode 26.6.

### Not yet verifiable

- No real modem is reachable in this environment. Login, certificate, session, and page behavior remain untested.

