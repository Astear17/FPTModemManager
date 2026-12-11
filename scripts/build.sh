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
shasum -a 256 "$artifact_dir/FPTModemManager-unsigned.ipa" > "$artifact_dir/FPTModemManager-unsigned.ipa.sha256"
echo "Unsigned IPA: $artifact_dir/FPTModemManager-unsigned.ipa"
