#!/usr/bin/env python3
"""Check release version, newest changelog entry, and optionally built Info.plist.

Version scheme (Axilane):
  CWReleaseVersion      1.0.0.1   four-part, shown in app and used for releases
  CFBundleShortVersionString 1.0.0  three-part, required by iOS
  CFBundleVersion       1         positive integer, equals the trailing revision

Upstream bump: 1.0.0.1 -> 1.0.1.1 (revision restarts at 1).
Local fix:     1.0.0.1 -> 1.0.0.2 (same upstream baseline, revision +1).
"""
import argparse
import json
import os
import plistlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KEYS = ('CWReleaseVersion', 'CFBundleShortVersionString', 'CFBundleVersion')
FOUR = r'(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){3}'
THREE = r'(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}'


def release_values(info):
    release, short, build = (info.get(k, '') for k in KEYS)
    if not all(isinstance(v, str) for v in (release, short, build)):
        raise ValueError('Release metadata must be strings')
    if not re.fullmatch(FOUR, release):
        raise ValueError('CWReleaseVersion must be four-part, e.g. 1.0.0.1')
    if not re.fullmatch(THREE, short):
        raise ValueError('CFBundleShortVersionString must be three-part (iOS requirement)')
    if release.rsplit('.', 1)[0] != short:
        raise ValueError('CFBundleShortVersionString must be the first three parts of CWReleaseVersion')
    if not re.fullmatch(r'[1-9][0-9]*', build):
        raise ValueError('CFBundleVersion must be a positive integer')
    if int(build) != int(release.rsplit('.', 1)[1]):
        raise ValueError('CFBundleVersion must equal the trailing revision of CWReleaseVersion')
    return release, short, build


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--built-plist', type=Path)
    parser.add_argument('--build-number', action='store_true', help='Print build number instead of release version')
    args = parser.parse_args()
    with (ROOT / 'App/Info.plist').open('rb') as f:
        info = plistlib.load(f)
    try:
        release, short, build = release_values(info)
    except ValueError as error:
        parser.error(str(error))
    notes = (ROOT / 'CHANGELOG.md').read_text(encoding='utf-8')
    # Only the Axilane section is governed by this scheme; the archived CarWithin
    # history below its own banner keeps the older three-part/Build headings.
    marker = notes.find('# CarWithin')
    scoped = notes[:marker] if marker != -1 else notes
    entries = re.findall(r'^## \[([0-9.]+)\]\s*$', scoped, re.M)
    if not entries or entries[0] != release:
        parser.error('Newest CHANGELOG.md heading must match CWReleaseVersion')
    for version in entries:
        if not re.fullmatch(FOUR, version):
            parser.error('Changelog versions must be four-part: %s' % version)
    if len(set(entries)) != len(entries):
        parser.error('Changelog versions must be unique')
    numbers = [tuple(int(x) for x in v.split('.')) for v in entries]
    if any(a <= b for a, b in zip(numbers, numbers[1:])):
        parser.error('Changelog versions must strictly decrease from newest to oldest')
    if args.built_plist:
        with args.built_plist.open('rb') as f:
            built = plistlib.load(f)
        identity = json.loads((ROOT / "Axilane/Identity/app-identity.json").read_text())
        expected = os.environ.get("TDS_BUNDLE_IDENTIFIER", identity["applicationId"])
        if built.get("CFBundleIdentifier") != expected:
            parser.error("Built application identity does not match configured bundle ID")
        if any(built.get(k) != info[k] for k in KEYS):
            parser.error('Built Info.plist version metadata does not match source')
    print(build if args.build_number else release)


if __name__ == '__main__':
    main()
