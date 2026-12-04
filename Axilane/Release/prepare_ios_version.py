#!/usr/bin/env python3
import plistlib
import re
from next_version import build_code
import sys
from pathlib import Path
version = sys.argv[1]
build = build_code(version)
p = Path("App/Info.plist")
info = plistlib.loads(p.read_bytes())
info.update(CWReleaseVersion=version, CFBundleShortVersionString=version, CFBundleVersion=str(build))
p.write_bytes(plistlib.dumps(info, sort_keys=False))
p = Path("CHANGELOG.md")
notes = p.read_text()
if not re.search(r"^## \["+re.escape(version)+r"\]$", notes, re.M):
    title, sep, rest = notes.partition("\n")
    p.write_text(title+"\n\n## ["+version+"]\n\n- Axilane iOS independent platform build.\n"+rest)
