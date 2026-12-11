#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash ./scripts/prepare_config.sh
xcodebuild -version
swift test
xcodegen generate --spec project.yml
derived_data="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/FPTModemManagerDerivedData"
artifact_dir="${ARTIFACT_DIR:-$PWD/artifacts}"
mkdir -p "$artifact_dir"
xcodebuild -project FPTModemManager.xcodeproj -scheme FPTModemManager \
  -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$derived_data" CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' clean build
app="$derived_data/Build/Products/Release-iphoneos/FPTModemManager.app"
plist="$app/Info.plist"
test -d "$app"
executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")"
package_type="$(/usr/libexec/PlistBuddy -c 'Print :CFBundlePackageType' "$plist")"
test "$executable" = FPTModemManager
test "$package_type" = APPL
test -x "$app/$executable"
echo "Validated Info.plist: CFBundleExecutable=$executable CFBundlePackageType=$package_type"
package_dir="$(mktemp -d)"
trap 'rm -rf "$package_dir"' EXIT
mkdir -p "$package_dir/Payload"
ditto "$app" "$package_dir/Payload/FPTModemManager.app"
(
  cd "$package_dir"
  /usr/bin/zip -qry "$artifact_dir/FPTModemManager-unsigned.ipa" Payload
)
unzip -t "$artifact_dir/FPTModemManager-unsigned.ipa" >/dev/null
packaged_app="Payload/FPTModemManager.app"
unzip -Z1 "$artifact_dir/FPTModemManager-unsigned.ipa" | grep -Fx "$packaged_app/Info.plist" >/dev/null
packaged_plist="$(mktemp)"
trap 'rm -rf "$package_dir"; rm -f "$packaged_plist"' EXIT
unzip -p "$artifact_dir/FPTModemManager-unsigned.ipa" "$packaged_app/Info.plist" > "$packaged_plist"
packaged_executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$packaged_plist")"
packaged_type="$(/usr/libexec/PlistBuddy -c 'Print :CFBundlePackageType' "$packaged_plist")"
test "$packaged_executable" = FPTModemManager
test "$packaged_type" = APPL
echo "Validated packaged Info.plist: CFBundleExecutable=$packaged_executable CFBundlePackageType=$packaged_type"
shasum -a 256 "$artifact_dir/FPTModemManager-unsigned.ipa" > "$artifact_dir/FPTModemManager-unsigned.ipa.sha256"
echo "Unsigned IPA: $artifact_dir/FPTModemManager-unsigned.ipa"
