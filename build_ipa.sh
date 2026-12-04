#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
mode="${1:---auto}"
[[ $# -le 1 && ( "$mode" == --auto || "$mode" == --public || "$mode" == --local-only ) ]] || { echo 'Usage: bash build_ipa.sh [--auto|--public|--local-only]' >&2; exit 1; }
# Default: use the local identity if all required files exist; --public excludes it.
[[ "$(uname -s)" == Darwin ]] || { echo 'Requires macOS and Xcode.' >&2; exit 1; }
mkdir -p build
source_version="$(python3 Tools/check_release.py)"
release_version="${AXILANE_BUILD_VERSION:-$(python3 Axilane/Release/next_version.py ios --current)}"
requested_build="${AXILANE_BUILD_NUMBER:-$(python3 Axilane/Release/next_version.py ios --current --build-number)}"
if [[ "$release_version" != "$source_version" || "$requested_build" != "$(python3 Tools/check_release.py --build-number)" ]]; then
    python3 Axilane/Release/prepare_ios_version.py "$release_version" "$requested_build"
fi
release_version="$(python3 Tools/check_release.py)"
build_number="$(python3 Tools/check_release.py --build-number)"
# Public release identity is independent of the native build number.
ipa_name="Axilane-${release_version}-unsigned.ipa"
if [[ "$mode" == --local-only ]]; then
    umask 077
    ipa_name="Axilane-${release_version}-local-only.ipa"
fi
include_identity=false
if [[ "$mode" != --public ]]; then
    count=0
    for name in certificate.p7b leaf.cer private.x963; do
        src="$root/App/BundledIdentity/$name"
        if [[ -e "$src" || -L "$src" ]]; then
            [[ -f "$src" && ! -L "$src" ]] || { echo 'Invalid local identity file.' >&2; exit 1; }
            count=$((count+1))
        fi
    done
    if [[ "$count" == 3 ]]; then
        include_identity=true
        umask 077
        echo 'Local identity will be embedded. Do not publicly distribute confidential credentials.' >&2
    elif [[ "$count" != 0 || "$mode" == --local-only ]]; then
        echo 'Incomplete local identity. Supply all three files, or build with --public.' >&2; exit 1
    fi
fi
echo "Release: $release_version / Build $build_number ($mode)"
if [[ "$mode" == --public ]]; then
    unset TDS_BUNDLE_IDENTIFIER
fi
python3 Tools/generate_project.py
xcodebuild -project Axilane.xcodeproj -scheme Axilane -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO -derivedDataPath "$root/build/Axilane-Public-Release" build > "$root/build/Axilane-build.log" 2>&1 || {
    log="$root/build/Axilane-build.log"
    echo "Build failed. Full log: $log" >&2
    echo '--- Compiler errors (with context) ---' >&2
    if ! grep -n -E -C 3 '(^|[[:space:]])(fatal )?error:|Undefined symbols|duplicate symbol|ld: |unable to type-check' "$log" >&2; then
        tail -n 160 "$log" >&2
    fi
    echo '--- Last 25 lines ---' >&2
    tail -n 25 "$log" >&2
    exit 1
}
app="$root/build/Axilane-Public-Release/Build/Products/Release-iphoneos/Axilane.app"
python3 Tools/check_release.py --built-plist "$app/Info.plist" >/dev/null
python3 -c 'import plistlib,sys; from pathlib import Path; p=Path(sys.argv[1]); a=plistlib.loads((p/"Info.plist").read_bytes()); w=plistlib.loads((p/"PlugIns/ProjectionWidget.appex/Info.plist").read_bytes()); assert w["CFBundleIdentifier"] == a["CFBundleIdentifier"] + ".ProjectionWidget"; assert all(w[k] == a[k] for k in ("CFBundleVersion","CFBundleShortVersionString"))' "$app"
stage="$(mktemp -d "$root/build/ipa-stage.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/Payload"
ditto "$app" "$stage/Payload/Axilane.app"
if [[ "$include_identity" == true ]]; then
    # Stage locally authorized resources without tracking them in Git or Xcode.
    for name in certificate.p7b leaf.cer private.x963; do
        src="$root/App/BundledIdentity/$name"
        [[ -f "$src" && ! -L "$src" ]] || { echo 'Local identity files missing or invalid.' >&2; exit 1; }
        cp "$src" "$stage/Payload/Axilane.app/$name"
    done
fi
(cd "$stage" && zip -qry "$stage/$ipa_name" Payload)
unzip -tq "$stage/$ipa_name"
if [[ "$include_identity" == false ]]; then
    python3 Tools/verify_public.py --ipa "$stage/$ipa_name"
fi
mv -f "$stage/$ipa_name" "$root/build/$ipa_name"
echo "IPA: $root/build/$ipa_name"

