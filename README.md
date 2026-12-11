# FPT MM

An independent native iOS app for reading an FPT AX3000HV2 modem over the local network. Phase 2 provides the read-only core, credential setup, Settings, and a native Diagnostics screen. Real modem login and TLS behavior remain unverified.

## Build

The iOS bundle name remains `FPTModemManager`; the app interface and IPA use the `FPT MM` brand. The project is generated with XcodeGen from `project.yml`. On macOS with Xcode, XcodeGen, and Swift installed, run `bash scripts/build.sh`. It runs package tests, builds Release for a generic iOS device, validates app metadata, and creates `artifacts/FPT MM.ipa`.

CI uses the runner's default Xcode and uploads the unsigned IPA as an Actions artifact named `FPT MM.ipa`. An unsigned IPA is not guaranteed to install until it is signed for the device; the owner can re-sign it during sideloading with Feather or KSign.

## First launch and credentials

On first launch, the app asks only for the modem username and web login password. Both are stored in the iPhone's Keychain with `WhenUnlockedThisDeviceOnly` accessibility. Settings lets the owner update them. If the bundled `Config/modem_password.txt` exists and contains a value, the app imports it into Keychain once; the username is still entered on the device.

`Config/modem_password.txt` is ignored by git. CI creates it from the `MODEM_PASSWORD` repository secret when set, or as an empty resource when unset. An IPA built with a nonempty password resource **contains that password**. Use a private repository and private Actions artifacts, and never share that IPA. Never commit the file.

## TLS trust

Certificate validation is not bypassed. iOS system trust is attempted first. If it fails for `192.168.1.1`, Diagnostics shows the leaf certificate subject, issuer, and validity dates and asks for explicit approval. Its DER bytes are stored in Keychain for this host only and must match exactly on later connections. A changed certificate is blocked and requires explicit re-approval. This confirmation cannot safely be removed for an untrusted/self-signed certificate; it is separate from first-launch credential setup. No global ATS bypass is configured.

## Scope and limitations

Dashboard now reports only whether the verified device-info page returned HTTP 200 and when it last did so. Model, WAN, Wi-Fi, Devices, and Logs remain unavailable pending sanitized real modem response evidence. Diagnostics performs only allowlisted GET requests. The Phase 2 login digest (`uid` and `psw` as lowercase SHA-256 hex) is an unverified hypothesis until tested against the real modem. Do not interpret a successful HTTP response alone as proof of authentication.

## Layout and device validation

Credential forms use native SwiftUI `Form` and `NavigationStack` containers, keyboard dismissal and a Done control, with no fixed device dimensions or aspect ratio. The app targets iPhone. The reported 4:3 rendering and keyboard sizing still need visual confirmation on a real iPhone; no device was accessed during this repository work.
