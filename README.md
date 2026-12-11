# FPT Modem Manager

An independent native iOS app for reading an FPT AX3000HV2 modem over the local network. Phase 1 provides the build foundation; Phase 2 adds the read-only core and a Diagnostics screen. Real modem login and TLS behavior remain unverified.

## Build

The project is generated with XcodeGen from `project.yml`. On macOS with Xcode, XcodeGen, and Swift installed, run `bash scripts/build.sh`. It runs package tests, builds Release for a generic iOS device, validates app metadata, and creates `artifacts/FPTModemManager-unsigned.ipa`.

CI uses the runner's default Xcode and uploads the unsigned IPA as an Actions artifact. An unsigned IPA is not guaranteed to install until it is signed for the device; the owner can re-sign it during sideloading with Feather or KSign.

## Password resource

`Config/modem_password.txt` is ignored by git. CI creates it from the `MODEM_PASSWORD` repository secret when set, or as an empty resource when unset. Diagnostics currently takes credentials for one transient attempt and clears the password field after use. It does not yet load the bundled password into Keychain or provide persistent credential settings. Never commit the file. An IPA built with a nonempty password resource **contains that password**. Use a private repository and private Actions artifacts, and never share that IPA.

The app uses local network access for diagnostics. Certificate trust is evaluated by the system first. If it fails for `192.168.1.1`, the app blocks the request and shows the leaf certificate subject, issuer, and validity dates. The user can explicitly approve it; its DER bytes are stored in Keychain for this host only and must match exactly on later connections. A changed certificate is blocked and requires explicit approval. This flow has not been verified against the real modem. No global ATS bypass is configured.

The Phase 2 login digest (`uid` and `psw` as lowercase SHA-256 hex) implements the observed browser behavior and remains an unverified hypothesis until tested on a real session. Diagnostics never copies credentials or cookies. Login does not retry after a failure without explicit user confirmation.
