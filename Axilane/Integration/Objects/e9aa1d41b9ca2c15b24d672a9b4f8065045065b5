#!/usr/bin/env python3
"""Require explicit review before changing protected custom files."""
import hashlib, json, plistlib, sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
manifest=json.loads((root/'Tools/axilane-protected.json').read_text())
failed=[]
for name, expected in manifest.items():
    p=root/name
    if not p.is_file() or hashlib.sha256(p.read_bytes()).hexdigest()!=expected:
        failed.append(name)
for name in (root/'Tools/axilane-brand-paths.txt').read_text().splitlines():
    p=root/name
    actual=[p] if p.is_file() else [x for x in p.rglob('*') if x.is_file()]
    failed.extend(str(x.relative_to(root)) for x in actual if str(x.relative_to(root)) not in manifest)
info=plistlib.loads((root/'App/Info.plist').read_bytes())
if info.get('CFBundleDisplayName')!='Axilane iOS' or 'oooooohmygad/Axilane' not in (root/'Axilane/Release/AppReleaseService.swift').read_text():
    failed.append('independent brand or update source')
if failed:
    print('Protected changes require review; do not blindly regenerate hashes:',*sorted(set(failed)),sep='\n'); sys.exit(1)
print(f'{len(manifest)} protected files verified')
