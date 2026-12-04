#!/usr/bin/env python3
import plistlib
import re
import sys
from pathlib import Path
version, build = sys.argv[1:]
if not re.fullmatch(r"(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}", version) or not re.fullmatch(r"[1-9]\d*", build):
    raise SystemExit("Invalid release version")
p = Path("App/Info.plist")
info = plistlib.loads(p.read_bytes())
info.update(CWReleaseVersion=version, CFBundleShortVersionString=version, CFBundleVersion=build)
p.write_bytes(plistlib.dumps(info, sort_keys=False))
p = Path("CHANGELOG.md")
notes = p.read_text()
if not re.search(r"^## \["+re.escape(version)+r"\]$", notes, re.M):
    title, sep, rest = notes.partition("\n")
    p.write_text(title+"\n\n## ["+version+"]\n\n- Axilane iOS independent platform build.\n"+rest)
