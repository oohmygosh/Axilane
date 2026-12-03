#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:-1.0.0.1}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[1-9][0-9]*$ ]]
mkdir -p build
(cd android && bash ./gradlew --no-daemon :app:assembleDebug :app:testDebugUnitTest "-PaxilaneVersion=$version" "-PaxilaneBuild=${version##*.}")
cp android/app/build/outputs/apk/debug/app-debug.apk "build/Axilane-Android-$version.apk"
