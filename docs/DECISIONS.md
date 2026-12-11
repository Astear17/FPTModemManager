# Decisions

## Phase 1

- The app and the local `ModemCore` package share one repository. XcodeGen links the package by local path, while `swift test` validates the package independently.
- `prepare_config.sh` creates an empty ignored password resource when no secret is configured, keeping XcodeGen's resource list deterministic. A later phase will import a nonempty resource into Keychain at first launch.
- The app has placeholder tabs only. No modem requests or credential handling are implemented in Phase 1.
- The build follows EyeRest's generic iOS device, disabled signing, `Payload/*.app` IPA packaging, and Info.plist validation. It uses the runner's default Xcode instead of EyeRest's pinned version, per this project's brief.
- No app transport security exception is added until testing shows one is needed.
- The Phase 1 secret guard scans tracked files in the current working tree for the configured password, sourced from `MODEM_PASSWORD` or the ignored local password file. It does not scan prior Git history.

## Phase 2

- The JavaScript parser scans only `<script>` blocks and never evaluates JavaScript. It returns scalar values and raw array literals; sensitive-key assignments are masked before entering a snapshot.
- `ModemHTTPClient` exposes one request operation, `get`, and rejects any host other than `192.168.1.1` and any endpoint outside the observed allowlist. Request bodies cannot be supplied.
- The cookie SHA-256 scheme is a replaceable `AuthStrategy` hypothesis. Network failures do not count as failed credentials and do not trigger login retries.
- TLS checks system trust first. A failed system evaluation is blocked for user review; a confirmed leaf DER is stored in Keychain for only the modem host. Any later DER change is blocked.
- `LogTailDiff` compares unknown log text without assuming a grammar; no live polling engine or log screen is included in this phase.
- Synthetic fixtures contain fake values only. `sanitize_har.py` loads response content in memory, redacts before writing, and never writes raw HAR bodies.
