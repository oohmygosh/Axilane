#!/usr/bin/env python3
import json, os, re, subprocess, sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
identity=json.loads((root/"Axilane/Identity/app-identity.json").read_text())["applicationId"]
apk,version=sys.argv[1:]
sdk=os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
if not sdk: raise SystemExit("Android SDK required for package verification")
tool=Path(sdk)/"build-tools/37.0.0"/("aapt2.exe" if os.name=="nt" else "aapt2")
badging=subprocess.check_output([str(tool),"dump","badging",apk],text=True)
line=next((l for l in badging.splitlines() if l.startswith("package:")),"")
fields=dict(re.findall(r"(name|versionName|versionCode)='([^']*)'",line))
expected=dict(name=identity,versionName=version,versionCode=version.rsplit(".",1)[1])
if fields!=expected: raise SystemExit(f"APK metadata mismatch: {fields} != {expected}")
print("Verified APK identity and version:",identity,version)
