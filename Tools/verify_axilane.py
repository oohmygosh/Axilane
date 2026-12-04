#!/usr/bin/env python3
"""Require explicit review before changing protected custom files."""
import hashlib, json, plistlib, sys, re, subprocess
import xml.etree.ElementTree as ET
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
    if not p.exists():
        failed.append(name)
        continue
    actual=[p] if p.is_file() else [x for x in p.rglob('*') if x.is_file() and '__pycache__' not in x.parts and x.suffix != '.pyc']
    failed.extend(str(x.relative_to(root)) for x in actual if str(x.relative_to(root)) not in manifest)
info=plistlib.loads((root/'App/Info.plist').read_bytes())
if info.get('CFBundleDisplayName')!='Axilane' or info.get('CFBundleName')!='Axilane' or 'oooooohmygad/Axilane' not in (root/'Axilane/Release/AppReleaseService.swift').read_text():
    failed.append('independent brand or update source')
for p in (root/'App/Localization').rglob('InfoPlist.strings'):
    names = re.findall(r'(?:^|\n)\s*"?CFBundleDisplayName"?\s*=\s*"([^"]*)"\s*;', p.read_text(encoding='utf-8-sig'))
    if names != ['Axilane']:
        failed.append(str(p.relative_to(root)))
for p in (root/'android/app/src/main/res').glob('values*/*.xml'):
    for node in ET.parse(p).getroot().findall("string[@name='app_name']"):
        if node.text != 'Axilane':
            failed.append(str(p.relative_to(root)))
if ET.parse(root/'android/app/src/main/res/values/strings.xml').getroot().findtext("string[@name='app_name']") != 'Axilane':
    failed.append('Android app_name')
if failed:
    print('Protected changes require review; do not blindly regenerate hashes:',*sorted(set(failed)),sep='\n'); sys.exit(1)
subprocess.run([sys.executable, str(root/'Tools/verify_identity.py')], check=True)
print(f'{len(manifest)} protected files verified')
