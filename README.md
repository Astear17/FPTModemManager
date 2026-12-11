# FPT Modem Manager

An independent native iOS app for reading an FPT AX3000HV2 modem over the local network. **Phase 1 contains only the build foundation and placeholder tabs.** It does not yet connect to the modem.

## Build

The project is generated with XcodeGen from `project.yml`. On macOS with Xcode, XcodeGen, and Swift installed, run `bash scripts/build.sh`. It runs package tests, builds Release for a generic iOS device, validates app metadata, and creates `artifacts/FPTModemManager-unsigned.ipa`.

CI uses the runner's default Xcode and uploads the unsigned IPA as an Actions artifact. An unsigned IPA is not guaranteed to install until it is signed for the device; the owner can re-sign it during sideloading with Feather or KSign.

## Password resource

`Config/modem_password.txt` is ignored by git. CI creates it from the `MODEM_PASSWORD` repository secret when set, or as an empty resource when unset. Phase 1 only prepares this optional resource. Runtime credential loading, Keychain storage, and the login screen are not implemented yet; they are planned for Phase 2. Never commit the file. An IPA built with a nonempty password resource **contains that password**. Use a private repository and private Actions artifacts, and never share that IPA.

The app will use local network access in later phases. Certificate trust handling is not yet implemented; no global TLS exception is present.
