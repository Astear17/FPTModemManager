# Decisions

## Phase 1

- The app and the local `ModemCore` package share one repository. XcodeGen links the package by local path, while `swift test` validates the package independently.
- `prepare_config.sh` creates an empty ignored password resource when no secret is configured, keeping XcodeGen's resource list deterministic. A later phase will import a nonempty resource into Keychain at first launch.
- The app has placeholder tabs only. No modem requests or credential handling are implemented in Phase 1.
- The build follows EyeRest's generic iOS device, disabled signing, `Payload/*.app` IPA packaging, and Info.plist validation. It uses the runner's default Xcode instead of EyeRest's pinned version, per this project's brief.
- No app transport security exception is added until testing shows one is needed.
- The Phase 1 secret guard scans tracked files in the current working tree for the configured password, sourced from `MODEM_PASSWORD` or the ignored local password file. It does not scan prior Git history.
