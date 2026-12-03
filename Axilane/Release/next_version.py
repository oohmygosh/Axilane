#!/usr/bin/env python3
"""Compute platform versions from immutable tags. Legacy v tags count for iOS only."""
import argparse
import re
import subprocess

def next_version(platform, tags, baseline="1.0.0.1"):
    prefix = {"ios": "ios-v", "android": "android-v"}[platform]
    pattern = re.compile(re.escape(prefix) + r"(\d+\.\d+\.\d+\.\d+)")
    versions = [tuple(map(int, baseline.split(".")))]
    for tag in tags:
        m = pattern.fullmatch(tag)
        if not m and platform == "ios":
            m = re.fullmatch(r"v(\d+\.\d+\.\d+\.\d+)(?:-enc)?", tag)
        if m:
            versions.append(tuple(map(int, m.group(1).split("."))))
    a,b,c,d = max(versions)
    return f"{a}.{b}.{c}.{d+1}"

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("platform", choices=["ios","android"])
    p.add_argument("--baseline", default="1.0.0.1")
    a = p.parse_args()
    tags = subprocess.check_output(["git","tag","--list"], text=True).splitlines()
    print(next_version(a.platform, tags, a.baseline))
