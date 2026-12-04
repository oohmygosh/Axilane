#!/usr/bin/env bash
# Build an unsigned release variant, then sign outside Gradle using a separately owned key.
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:?Specify the three-part release version}"
[[ "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]
build="${2:?Specify independent build number}"
[[ "$build" =~ ^[1-9][0-9]*$ ]]
: "${AXILANE_KEYSTORE:?Set the path to your private keystore outside the repository}"
: "${AXILANE_STORE_PASSWORD:?Set the keystore password}"
: "${AXILANE_KEY_PASSWORD:?Set the key password}"
[[ -f "$AXILANE_KEYSTORE" ]]
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
test -n "$sdk"
tools="$sdk/build-tools/37.0.0"
keytool -list -keystore "$AXILANE_KEYSTORE" -storepass:env AXILANE_STORE_PASSWORD -alias axilane >/dev/null
mkdir -p build
out="build/Axilane-Android-$version.apk"
rm -f "$out"
# Do not pass signing secrets into Gradle or its configuration cache.
(unset AXILANE_STORE_PASSWORD AXILANE_KEY_PASSWORD AXILANE_KEYSTORE; cd android; bash ./gradlew --no-daemon :app:assembleRelease :app:testDebugUnitTest "-PaxilaneVersion=$version" "-PaxilaneBuild=$build")
unsigned="android/app/build/outputs/apk/release/app-release-unsigned.apk"
test -s "$unsigned"
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
"$tools/zipalign" -P 16 -f 4 "$unsigned" "$temp/aligned.apk"
"$tools/apksigner" sign --ks "$AXILANE_KEYSTORE" --ks-key-alias axilane --ks-pass env:AXILANE_STORE_PASSWORD --key-pass env:AXILANE_KEY_PASSWORD --out "$temp/signed.apk" "$temp/aligned.apk"
"$tools/apksigner" verify --verbose --print-certs "$temp/signed.apk"
"$tools/zipalign" -c -P 16 4 "$temp/signed.apk"
python3 Tools/verify_android_apk.py "$temp/signed.apk" "$version" "$build"
mv "$temp/signed.apk" "$out"
echo "Release APK: $out"
