#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:-$(python3 Axilane/Release/next_version.py android --current)}"
[[ "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]
build="${2:?Specify independent build number}"
[[ "$build" =~ ^[1-9][0-9]*$ ]]
mkdir -p build
(cd android && bash ./gradlew --no-daemon :app:assembleDebug :app:testDebugUnitTest "-PaxilaneVersion=$version" "-PaxilaneBuild=$build")
cp android/app/build/outputs/apk/debug/app-debug.apk "build/Axilane-Android-$version.apk"
python3 Tools/verify_android_apk.py "build/Axilane-Android-$version.apk" "$version" "$build"
