#!/usr/bin/env python3
"""Check release version, newest changelog entry, and optionally built Info.plist."""
import argparse
import plistlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KEYS = ('CWReleaseVersion', 'CFBundleShortVersionString', 'CFBundleVersion')

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--built-plist', type=Path)
    parser.add_argument('--build-number', action='store_true', help='Print build number instead of release version')
    args = parser.parse_args()
    with (ROOT / 'App/Info.plist').open('rb') as f:
        info = plistlib.load(f)
    release, short, build = (info.get(k, '') for k in KEYS)
    if not all(isinstance(v, str) for v in (release, short, build)):
        parser.error('Release metadata must be strings')
    if not re.fullmatch(r'(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}', release) or release != short:
        parser.error('CWReleaseVersion must equal the three-part MotoLink iOS version')
    if not re.fullmatch(r'[1-9][0-9]*', build):
        parser.error('CFBundleVersion must be a positive integer')
    notes = (ROOT / 'CHANGELOG.md').read_text(encoding='utf-8')
    entries = re.findall(r'^## \[([0-9.]+)\] — Build ([0-9]+)\s*$', notes, re.M)
    if not entries or entries[0] != (release, build):
        parser.error('Newest CHANGELOG.md heading must match Info.plist release and build')
    last_by_version = {}
    for version, number in entries:
        if version in last_by_version and int(number) >= last_by_version[version]:
            parser.error('Changelog build numbers must decrease within each release version')
        last_by_version[version] = int(number)
    if args.built_plist:
        with args.built_plist.open('rb') as f:
            built = plistlib.load(f)
        if any(built.get(k) != info[k] for k in KEYS):
            parser.error('Built Info.plist version metadata does not match source')
    print(build if args.build_number else release)

if __name__ == '__main__':
    main()
