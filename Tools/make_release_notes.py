#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Build a GitHub Release body from the newest CHANGELOG entry for the exact IPA.

Body layout mirrors the upstream project's release notes:
    # MotoLink <version>

    <body paragraphs / bullets>

    ## 安装与更新

    ...
"""
import argparse
import plistlib
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read_ipa_versions(ipa):
    with zipfile.ZipFile(ipa) as archive:
        names = [n for n in archive.namelist() if re.fullmatch(r"Payload/[^/]+\.app/Info\.plist", n)]
        if len(names) != 1:
            raise SystemExit("expected exactly one main application Info.plist")
        info = plistlib.loads(archive.read(names[0]))
    version = info.get("CWReleaseVersion") or info["CFBundleShortVersionString"]
    return version, info["CFBundleVersion"], info.get("MinimumOSVersion", "16.0")


def changelog_section(version, build):
    """Return the Markdown body under the matching '## [version]' heading."""
    text = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8")
    heading = re.compile(r"^## \[%s\]\s*$" % re.escape(version), re.M)
    match = heading.search(text)
    if not match:
        raise SystemExit("CHANGELOG.md has no '## [%s]' heading" % version)
    rest = text[match.end():]
    # The entry ends at the next version heading, a horizontal rule, or the archived
    # CarWithin section that follows it -- never swallow unrelated history.
    stop = re.search(r"^(?:## \[|# CarWithin|---\s*$)", rest, re.M)
    if stop:
        rest = rest[: stop.start()]
    body = rest.strip()
    if not body:
        raise SystemExit("CHANGELOG entry for %s is empty" % version)
    # Drop sub-sections that are explicitly documentation-only, they add no user value.
    body = re.sub(r"^### .*（不(?:产生|新增).*?）\s*$.*?(?=^### |\Z)", "", body, flags=re.M | re.S)
    return body.strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ipa", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--asset-name", required=True, help="IPA asset file name shown in the notes")
    parser.add_argument("--extra-assets", default="", help="Comma separated extra asset names")
    parser.add_argument("--summary-output", type=Path, help="Optional plain-text summary for the update manifest")
    args = parser.parse_args()

    version, build, minimum = read_ipa_versions(args.ipa)
    body = changelog_section(version, build)

    extra = [x.strip() for x in args.extra_assets.split(",") if x.strip()]
    if args.summary_output:
        # Populate the small update dialog from the same entry without headings or Markdown list markers.
        lines = [line.strip().removeprefix("- ") for line in body.splitlines() if line.strip() and not line.startswith("#")]
        summary = "\n".join(lines)
        if len(summary.encode("utf-8")) > 2048:
            summary = summary.encode("utf-8")[:2045].decode("utf-8", errors="ignore").rstrip() + "…"
        args.summary_output.write_text(summary + "\n", encoding="utf-8")

    notes = "\n".join([
        f"# MotoLink {version}",
        "",
        body,
        "",
        "## 安装与更新",
        "",
        "下载 `%s` 并自行签名。覆盖安装时沿用之前安装所用的最终 Bundle ID 和兼容签名配置。"
        "最低部署目标为 iOS/iPadOS %s，旧系统仍需实测。" % (args.asset_name, minimum),
        "",
        "附件包括未签名 IPA、`ios-update.json`%s。" % ("、" + "、".join("`%s`" % e for e in extra) if extra else ""),
    ])
    args.output.write_text(notes.rstrip() + "\n", encoding="utf-8")
    print(args.output)


if __name__ == "__main__":
    sys.exit(main())
