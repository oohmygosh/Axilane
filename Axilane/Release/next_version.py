#!/usr/bin/env python3
"""Three-part versions; historical four-part tags remain immutable."""
import argparse
import json
import re
import subprocess
from pathlib import Path

THREE = r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}"

def parts(version):
    if not re.fullmatch(THREE, version):
        raise ValueError("Expected major.minor.patch")
    a,b,c = map(int, version.split("."))
    if not (1 <= a <= 2100 and 0 <= b <= 999 and 0 <= c <= 999):
        raise ValueError("Version components outside supported range")
    return a,b,c

def build_code(version):
    a,b,c = parts(version)
    return 100 + (a-1)*1000000 + b*1000 + c

def bump(v):
    a,b,c = v
    if c < 999: return a,b,c+1
    if b < 999: return a,b+1,0
    return a+1,0,0

def next_version(platform, tags, baseline="1.0.1", current=False):
    prefix = {"ios":"ios-v","android":"android-v"}[platform]
    floor = parts(baseline)
    published = []
    for tag in tags:
        match = re.fullmatch(re.escape(prefix) + r"(\d+\.\d+\.\d+(?:\.\d+)?)", tag)
        if not match and platform == "ios":
            match = re.fullmatch(r"v(\d+\.\d+\.\d+\.\d+)(?:-enc)?",tag)
        if not match: continue
        v = match.group(1)
        if v.count(".")==3:
            floor = max(floor, bump(parts(v.rsplit(".",1)[0])))
        else:
            published.append(parts(v))
    if published:
        highest = max(published)
        floor = max(floor, highest if current else bump(highest))
    value = ".".join(map(str,floor))
    parts(value)
    return value

if __name__ == "__main__":
    p=argparse.ArgumentParser()
    p.add_argument("platform",choices=["ios","android"])
    p.add_argument("--baseline")
    p.add_argument("--current",action="store_true")
    p.add_argument("--build-code", metavar="VERSION")
    a=p.parse_args()
    if a.build_code:
        print(build_code(a.build_code))
    else:
        tags=subprocess.check_output(["git","tag","--list"],text=True).splitlines()
        baseline=a.baseline or json.loads(Path(__file__).with_name("version-baselines.json").read_text())[a.platform]
        print(next_version(a.platform,tags,baseline,a.current))
