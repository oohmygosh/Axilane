#!/usr/bin/env python3
import plistlib
import re
import sys
from pathlib import Path
version = sys.argv[1]
if not re.fullmatch(r"\d+\.\d+\.\d+\.[1-9]\d*", version):
    raise SystemExit("Invalid release version")
p = Path("App/Info.plist")
info = plistlib.loads(p.read_bytes())
info.update(CWReleaseVersion=version, CFBundleShortVersionString=version.rsplit(".",1)[0], CFBundleVersion=version.rsplit(".",1)[1])
p.write_bytes(plistlib.dumps(info, sort_keys=False))
p = Path("CHANGELOG.md")
notes = p.read_text()
if not re.search(r"^## \["+re.escape(version)+r"\]$", notes, re.M):
    title, sep, rest = notes.partition("\n")
    p.write_text(title+"\n\n## ["+version+"]\n\n- Axilane iOS independent platform build.\n"+rest)
