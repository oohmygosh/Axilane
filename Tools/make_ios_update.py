#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Generate ios-update.json from the exact IPA. No upload is performed."""
import argparse
import hashlib
import json
import plistlib
import re
import zipfile
from pathlib import Path

from check_release import release_values


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa", type=Path)
    parser.add_argument("--notes", type=Path, required=True, help="UTF-8 update summary")
    parser.add_argument("--notes-en", type=Path, help="Optional UTF-8 English update summary")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--platform-tag", action="store_true")
    args = parser.parse_args()
    if args.ipa.resolve() == args.output.resolve():
        parser.error("output must not overwrite the IPA")
    with zipfile.ZipFile(args.ipa) as archive:
        if archive.testzip() is not None:
            parser.error("invalid IPA ZIP")
        names = [n for n in archive.namelist() if re.fullmatch(r"Payload/[^/]+\.app/Info\.plist", n)]
        if len(names) != 1:
            parser.error("expected exactly one main application Info.plist")
        info = plistlib.loads(archive.read(names[0]))
    identity = json.loads((Path(__file__).resolve().parents[1] / "Axilane/Identity/app-identity.json").read_text())["applicationId"]
    if info.get("CFBundleIdentifier") != identity:
        parser.error("IPA bundle identifier does not match Axilane")
    if info.get("CFBundleName") != "Axilane":
        parser.error("expected a Axilane application")
    try:
        version, _, build_text = release_values(info)
    except ValueError as error:
        parser.error(str(error))
    minimum = info.get("MinimumOSVersion", "")
    if not isinstance(minimum, str) or not re.fullmatch(r"[0-9]+(?:\.[0-9]+){0,2}", minimum):
        parser.error("missing or invalid minimum iOS version")
    notes = args.notes.read_text(encoding="utf-8").strip()
    if not notes:
        parser.error("notes must not be empty")
    digest = hashlib.sha256()
    with args.ipa.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    metadata = dict(schemaVersion=1, product="Axilane", platform="ios", bundleIdentifier=identity, version=version,
                    build=int(build_text), minimumOSVersion=minimum, releaseTag=f"{'ios-' if args.platform_tag else ''}v{version}",
                    ipaName=args.ipa.name, size=args.ipa.stat().st_size,
                    sha256=digest.hexdigest(), notes=notes)
    if args.notes_en is not None:
        notes_en = args.notes_en.read_text(encoding="utf-8").strip()
        if not notes_en:
            parser.error("English notes must not be empty when supplied")
        metadata["notesEn"] = notes_en
    args.output.write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(args.output)


if __name__ == "__main__":
    main()
