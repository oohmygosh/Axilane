#!/usr/bin/env python3
"""Independent public versions and native build numbers from immutable tags."""
import argparse
import json
import re
import subprocess
from pathlib import Path
PART = r"(?:0|[1-9][0-9]*)"
VERSION = rf"{PART}\.{PART}\.{PART}"

def allocation(platform, tags, baseline="1.0.0", baseline_build=2, current=False):
    prefix = {"ios": "ios-v", "android": "android-v"}[platform]
    versions = [tuple(map(int, baseline.split(".")))]
    legacy_build = baseline_build
    modern = set()
    for tag in tags:
        match = re.fullmatch(re.escape(prefix) + rf"({VERSION})(?:\.([1-9][0-9]*))?", tag)
        if not match and platform == "ios":
            match = re.fullmatch(rf"v({VERSION})\.([1-9][0-9]*)(?:-enc)?", tag)
        if not match:
            continue
        version = tuple(map(int, match[1].split(".")))
        versions.append(version)
        if match[2]:
            legacy_build = max(legacy_build, int(match[2]))
        else:
            modern.add(version)
    a, b, c = max(versions)
    return f"{a}.{b}.{c if current else c+1}", legacy_build + len(modern) + (0 if current else 1)

def next_version(platform, tags, baseline="1.0.0", current=False):
    return allocation(platform, tags, baseline, current=current)[0]

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("platform", choices=["ios", "android"])
    p.add_argument("--current", action="store_true")
    p.add_argument("--build-number", action="store_true")
    a = p.parse_args()
    tags = subprocess.check_output(["git", "tag", "--list"], text=True).splitlines()
    baseline = json.loads(Path(__file__).with_name("version-baselines.json").read_text())
    version, build = allocation(a.platform, tags, baseline[a.platform], baseline[a.platform+"Build"], a.current)
    print(build if a.build_number else version)
