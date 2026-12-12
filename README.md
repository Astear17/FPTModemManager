# FPT MM

An independent native iOS app for reading an FPT AX3000HV2 modem over the local network. The app provides a shared authenticated session, evidence-gated Device Info Dashboard, read-only Devices, Ethernet Ports, Logs, WAN, LAN, Wi-Fi and masked Raw Explorer views. Native authentication and live values remain unverified until tested on the owner's iPhone and modem.

## Build

The iOS bundle name remains `FPTModemManager`; the app interface and IPA use the `FPT MM` brand. The project is generated with XcodeGen from `project.yml`. On macOS with Xcode, XcodeGen, and Swift installed, run `bash scripts/build.sh`. It runs package tests, builds Release for a generic iOS device, validates app metadata, and creates `artifacts/FPT MM.ipa`.

CI uses the runner's default Xcode and uploads the unsigned IPA as an Actions artifact named `FPT MM.ipa`. An unsigned IPA is not guaranteed to install until it is signed for the device; the owner can re-sign it during sideloading with Feather or KSign.

## First launch and credentials

On first launch, the app asks only for the modem username and web login password. Both are stored in the iPhone's Keychain with `WhenUnlockedThisDeviceOnly` accessibility. Settings lets the owner update them. The release package excludes the local credential file.

The app never bundles the modem password. First use asks for the username and password, which are stored only in the iOS Keychain with `WhenUnlockedThisDeviceOnly`. CI does not read `MODEM_PASSWORD` and no build-time credential injection exists. The owner should manually delete any obsolete `MODEM_PASSWORD` repository secret from GitHub repository settings. Historical public IPA artifacts created before this change may require manual deletion; rotate the modem password if it was included in one.

## TLS trust

Certificate validation is not bypassed. iOS system trust is attempted first. If it fails for `192.168.1.1`, Diagnostics shows the leaf certificate subject, issuer, and validity dates and asks for explicit approval. Its DER bytes are stored in Keychain for this host only and must match exactly on later connections. A changed certificate is blocked and requires explicit re-approval. This confirmation cannot safely be removed for an untrusted/self-signed certificate; it is separate from first-launch credential setup. No global ATS bypass is configured.

## Scope and limitations

Dashboard and the monitoring views use only authenticated, allowlisted GET requests. Authentication requires protected Device Info markers; HTTP status alone is not sufficient. An active-user response never invokes `reqBlockLogin`. Fields absent from a response remain unavailable, and Raw Explorer masks sensitive variables. The `uid` and `psw` lowercase SHA-256 cookie construction remains an unverified hypothesis until tested against the real modem.

If a protected request returns HTTP 401 or fails Device Info verification, the shared session enters a recoverable reauthentication state. An explicit “Sign in and refresh” starts a fresh login attempt; it is not permanently blocked by a previous request failure. Diagnostics uses a separate temporary session and does not mutate the Overview session.

## Layout and device validation

Credential forms use native SwiftUI `Form` and `NavigationStack` containers, keyboard dismissal and a Done control, with no fixed device dimensions or aspect ratio. The app targets iPhone. The reported 4:3 rendering and keyboard sizing still need visual confirmation on a real iPhone; no device was accessed during this repository work.
