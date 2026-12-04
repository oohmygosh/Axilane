#!/usr/bin/env python3
import json, os, re, subprocess, sys
from pathlib import Path


def package_fields(badging):
    lines = [line for line in badging.splitlines() if line.startswith("package:")]
    if len(lines) != 1:
        raise ValueError("Expected exactly one APK package line")
    # AAPT2 also emits platformBuildVersionName and compileSdkVersionCodename.
    # Require the complete field name instead of matching suffixes.
    pairs = re.findall(r"(?:^|\s)(name|versionName|versionCode)='([^']*)'(?=\s|$)", lines[0])
    if len(pairs) != 3 or len({key for key, _ in pairs}) != 3:
        raise ValueError("Missing or duplicate APK package metadata")
    return dict(pairs)


def verify_badging(badging, identity, version, build):
    fields = package_fields(badging)
    expected = dict(name=identity, versionName=version, versionCode=str(build))
    if fields != expected:
        raise ValueError(f"APK metadata mismatch: {fields} != {expected}")


def self_test():
    identity, version, build = "com.hanlinlin.axilane", "1.0.1", "3"
    badging = "package: name='com.hanlinlin.axilane' versionCode='3' versionName='1.0.1' platformBuildVersionName='17' compileSdkVersionCodename='17'\nsdkVersion:'26'\n"
    verify_badging(badging, identity, version, build)
    for invalid in (
        badging.replace("name='com.hanlinlin.axilane'", "name='com.example.other'"),
        badging.replace("versionName='1.0.1'", "versionName='1.0.0'"),
        badging.replace("versionCode='3'", "versionCode='2'"),
        badging.replace("name='com.hanlinlin.axilane'", "compileSdkVersionCodename='com.hanlinlin.axilane'"),
        badging.replace("versionCode='3'", "versionCode='3' versionCode='3'"),
        badging + badging,
    ):
        try:
            verify_badging(invalid, identity, version, build)
        except ValueError:
            continue
        raise AssertionError("Invalid APK metadata was accepted")
    print("APK metadata parser: 7 regression cases passed")


def main():
    if sys.argv[1:] == ["--self-test"]:
        self_test()
        return
    root = Path(__file__).resolve().parents[1]
    identity = json.loads((root / "Axilane/Identity/app-identity.json").read_text())["applicationId"]
    apk, version, build = sys.argv[1:]
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    if not sdk:
        raise SystemExit("Android SDK required for package verification")
    tool = Path(sdk) / "build-tools/37.0.0" / ("aapt2.exe" if os.name == "nt" else "aapt2")
    badging = subprocess.check_output([str(tool), "dump", "badging", apk], text=True)
    verify_badging(badging, identity, version, build)
    print("Verified APK identity and version:", identity, version)


if __name__ == "__main__":
    main()
