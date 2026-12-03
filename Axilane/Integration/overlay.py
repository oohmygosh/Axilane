#!/usr/bin/env python3
"""Materialize the Axilane overlay on a pristine upstream Git tree.

No git merge, checkout of upstream in the product tree, or force-push.
An overlapping edit is an integration failure, never permission to lose code.
All executable upstream code is tested in a separate read-only Actions job.
"""
import argparse
import difflib
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import plistlib
import re
import subprocess
import tempfile

PREFIX = "Axilane/Integration/"
OBJECTS = PREFIX + "Objects/"
OVERLAY = PREFIX + "overlay.json"
STATE = PREFIX + "overlay-state.json"
PATCH = PREFIX + "Changes.patch"
PROTECTED = "Tools/axilane-protected.json"
UPSTREAM_DIR = "Upstream/CarWithin/"
REVISION = "Upstream/revision.json"
SHA = re.compile(r"[0-9a-f]{40}\Z")
MODES = {"100644", "100755"}
PRODUCT_FILES = {
    "README.md", "README.en.md", "README.zh-CN.md", "SOURCE-BUILD.md",
    "android/README.md", "android/README.en.md", "CHANGELOG.md",
    "App/Support/supporters.json", "App/Assets.xcassets/Contents.json",
}
PRODUCT_PREFIXES = (
    "Axilane/", "Branding/", "Axilane.xcodeproj/", "TDSCarKit.xcodeproj/",
    "Sources/TDSCarKitCore/Axilane/", "Tests/TDSCarKitCoreTests/Axilane/",
    ".githooks/", "App/Assets.xcassets/AppIcon.appiconset/",
    "App/Assets.xcassets/BrandMark.imageset/",
    "App/Assets.xcassets/LaunchBackground.colorset/",
)
VERSION_KEYS = {
    "CFBundleDisplayName", "CFBundleName", "CFBundleShortVersionString",
    "CFBundleVersion", "CWReleaseVersion", "MotoLinkUpstreamVersion",
}
MISSING = object()


class Overlap(Exception):
    """The two edits cannot be combined without making a semantic choice."""


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def git(*args, data=None, env=None):
    return subprocess.run(
        ["git", *args], input=data, stdout=subprocess.PIPE,
        check=True, env=env
    ).stdout


def rev(value):
    require(bool(SHA.fullmatch(value)), "Expected an exact commit SHA")
    return value


def blob(sha):
    return git("cat-file", "blob", rev(sha))


def write_blob(data):
    return git("hash-object", "-w", "--stdin", data=data).decode().strip()


def checked_path(path):
    p = PurePosixPath(path)
    require(
        bool(path) and not p.is_absolute() and ".." not in p.parts
        and not any(x.lower() == ".git" for x in p.parts),
        "Unsafe Git path"
    )
    return path


def tree(ref):
    result = {}
    for row in git("ls-tree", "-r", "--full-tree", "-z", ref).split(b"\0"):
        if not row:
            continue
        meta, path = row.split(b"\t", 1)
        mode, kind, sha = meta.decode().split()
        path = checked_path(os.fsdecode(path))
        require(kind == "blob" and mode in MODES,
                "Unsupported submodule or symlink: " + path)
        result[path] = (mode, rev(sha))
    return result


def make_tree(files):
    with tempfile.TemporaryDirectory(prefix="axilane-index-") as d:
        env = dict(os.environ, GIT_INDEX_FILE=str(Path(d) / "index"))
        git("read-tree", "--empty", env=env)
        data = b"".join(
            (mode + " " + sha + "\t").encode() + os.fsencode(checked_path(p)) + b"\0"
            for p, (mode, sha) in sorted(files.items())
        )
        git("update-index", "-z", "--index-info", data=data, env=env)
        return git("write-tree", env=env).decode().strip()


def commit(tree_sha, parents, message):
    args = ["commit-tree", tree_sha]
    for parent in dict.fromkeys(parents):
        args.extend(["-p", rev(parent)])
    return git(*args, data=(message + "\n").encode()).decode().strip()


def json_bytes(value):
    return (json.dumps(value, ensure_ascii=False, indent=2, sort_keys=True) + "\n").encode()


def put(files, path, data, mode="100644"):
    files[path] = (mode, write_blob(data))


def read_json(files, path):
    return json.loads(blob(files[path][1]))


def control(path):
    return (
        path.startswith(("Upstream/", PREFIX, "Axilane/Sync/", ".github/workflows/"))
        or path in {"Tools/sync_upstream.sh", PROTECTED, "AXILANE-SYNC.md"}
    )


def product_owned(path, brand_paths=()):
    return (
        path in PRODUCT_FILES or path.startswith(PRODUCT_PREFIXES)
        or any(path == p or path.startswith(p + "/") for p in brand_paths)
    )


def legal(path):
    name = PurePosixPath(path).name.lower()
    return any(word in name for word in ("license", "licence", "notice", "copying"))


def root_files(files):
    return {p: e for p, e in files.items() if not control(p)}


def state(files):
    return rev(read_json(files, STATE)["integratedUpstream"])


def record(entry):
    return {"mode": entry[0], "sha": entry[1]} if entry else None


def entry(value):
    if value is None:
        return None
    require(value["mode"] in MODES, "Unsupported overlay mode")
    return (value["mode"], rev(value["sha"]))


def capture(files, active, source_tree):
    """Archive exact before/after blobs plus reviewable Git diff, independently."""
    old = root_files(tree(active))
    current = root_files(files)
    changes = []
    for p in sorted(old.keys() | current.keys()):
        before, after = old.get(p), current.get(p)
        if before != after:
            changes.append({"path": p, "base": record(before), "custom": record(after)})
    for p in list(files):
        if p.startswith(OBJECTS):
            del files[p]
    for change in changes:
        for side in ("base", "custom"):
            value = change[side]
            if value:
                sha = rev(value["sha"])
                files[OBJECTS + sha] = ("100644", sha)
    put(files, OVERLAY, json_bytes({
        "schemaVersion": 1, "baseCommit": active, "changes": changes
    }))
    put(files, STATE, json_bytes({"schemaVersion": 1, "integratedUpstream": active}))
    # Binary patch is a review/export convenience; immutable objects are authoritative.
    changed = [c["path"] for c in changes]
    diff = git("--literal-pathspecs", "diff", "--no-ext-diff", "--no-renames",
               "--binary", active, source_tree, "--", *changed) if changed else b""
    put(files, PATCH, diff)
    return len(changes)


def restore_custom(files, active):
    manifest = read_json(files, OVERLAY)
    require(manifest["schemaVersion"] == 1 and manifest["baseCommit"] == active,
            "Overlay baseline mismatch")
    old = root_files(tree(active))
    custom = old.copy()
    seen = set()
    for change in manifest["changes"]:
        p = checked_path(change["path"])
        require(not control(p) and p not in seen, "Invalid or duplicate overlay path")
        seen.add(p)
        before, after = entry(change["base"]), entry(change["custom"])
        require(old.get(p) == before, "Overlay base mismatch: " + p)
        for e in (before, after):
            if e:
                require(files.get(OBJECTS + e[1]) == ("100644", e[1]),
                        "Missing independent overlay object: " + p)
        if after is None:
            custom.pop(p, None)
        else:
            custom[p] = after
    require(custom == root_files(files), "Product root differs from captured overlay; capture first")
    return old, custom


def scalar(base, custom, upstream, path):
    if custom == upstream:
        return custom
    if custom == base:
        return upstream
    if upstream == base:
        return custom
    raise Overlap(path)


def edits(base, version):
    matcher = difflib.SequenceMatcher(None, base, version, autojunk=False)
    return [(i, j, tuple(version[k:l])) for tag, i, j, k, l in matcher.get_opcodes()
            if tag != "equal"]


def token_merge(base, custom, upstream):
    """Resolve only provably disjoint edits within a line-level conflict hunk."""
    tokenize = lambda s: re.findall(r"\r\n|\n|[ \t]+|[\w]+|[^\w\s]|[^\S\r\n\t ]", s)
    b, c, u = [tokenize(s.decode("utf-8")) for s in (base, custom, upstream)]
    if max(len(b), len(c), len(u)) > 10000:
        raise Overlap("large overlapping hunk")
    left, right = edits(b, c), edits(b, u)
    if len(left) + len(right) > 1000:
        raise Overlap("complex overlapping hunk")
    combined = list(left)
    for other in right:
        if other in combined:
            continue
        i, j, _ = other
        for k, l, _ in left:
            if (i == j == k == l or max(i, k) < min(j, l)
                    or (i == j and k < i < l)
                    or (k == l and i < k < j)):
                raise Overlap("both sides changed the same tokens")
        combined.append(other)
    output, cursor = [], 0
    for i, j, replacement in sorted(combined, key=lambda e: (e[0], e[1])):
        if i < cursor:
            raise Overlap("overlapping token edits")
        output.extend(b[cursor:i])
        output.extend(replacement)
        cursor = j
    output.extend(b[cursor:])
    return "".join(output).encode()


def merge_text(base, custom, upstream):
    for value in (base, custom, upstream):
        if b"\0" in value:
            raise Overlap("binary content changed on both sides")
        try:
            value.decode("utf-8")
        except UnicodeDecodeError:
            raise Overlap("non-UTF-8 content changed on both sides")
    with tempfile.TemporaryDirectory(prefix="axilane-merge-") as d:
        paths = [Path(d) / n for n in ("custom", "base", "upstream")]
        for p, content in zip(paths, (custom, base, upstream)):
            p.write_bytes(content)
        result = subprocess.run(
            ["git", "merge-file", "-p", "--diff3", "-L", "AXILANE", "-L", "BASE",
             "-L", "CARWITHIN", *map(str, paths)],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE
        )
    if result.returncode == 0:
        return result.stdout
    if not 1 <= result.returncode <= 127:
        raise Overlap("merge-file error")
    pattern = re.compile(
        rb"^<<<<<<< AXILANE\n(.*?)^\|\|\|\|\|\|\| BASE\n(.*?)^=======\n(.*?)^>>>>>>> CARWITHIN(?:\n|$)",
        re.M | re.S
    )
    def resolve(match):
        c, b, u = match.groups()
        return token_merge(b, c, u)
    merged, count = pattern.subn(resolve, result.stdout)
    if count == 0 or re.search(rb"^(<<<<<<<|\|\|\|\|\|\|\||>>>>>>>)(?: |$)", merged, re.M):
        raise Overlap("unresolved line edits")
    return merged


def merge_value(base, custom, upstream, path=(), own_keys=frozenset()):
    if len(path) == 1 and path[0] in own_keys:
        return custom
    if custom == upstream or upstream == base:
        return custom
    if custom == base:
        return upstream
    if all(isinstance(x, dict) for x in (base, custom, upstream)):
        result = {}
        for key in sorted(base.keys() | custom.keys() | upstream.keys()):
            value = merge_value(base.get(key, MISSING), custom.get(key, MISSING),
                                upstream.get(key, MISSING), path + (key,), own_keys)
            if value is not MISSING:
                result[key] = value
        return result
    if all(isinstance(x, str) for x in (base, custom, upstream)):
        return token_merge(base.encode(), custom.encode(), upstream.encode()).decode()
    raise Overlap("structured value: " + ".".join(path))


def merge_content(path, base, custom, upstream):
    if path == "App/Info.plist":
        b, c, u = [plistlib.loads(x) for x in (base, custom, upstream)]
        merged = merge_value(b, c, u, own_keys=VERSION_KEYS)
        if "CFBundleShortVersionString" in u:
            merged["MotoLinkUpstreamVersion"] = u["CFBundleShortVersionString"]
        return plistlib.dumps(merged, sort_keys=False)
    if path.endswith(".xcstrings") or path.endswith(".json"):
        try:
            value = merge_value(*[json.loads(x) for x in (base, custom, upstream)])
            return json_bytes(value)
        except (UnicodeDecodeError, json.JSONDecodeError):
            pass
    return merge_text(base, custom, upstream)


def resolve_path(path, b, c, u, brand_paths):
    # Upstream legal notices must not disappear because of a local deletion.
    if legal(path) and u is not None and c is None:
        return u
    if product_owned(path, brand_paths) and not legal(path):
        return c
    if c == u or u == b:
        return c
    if c == b:
        return u
    if None in (b, c, u):
        raise Overlap("add/delete or path collision")
    mode = scalar(b[0], c[0], u[0], "file mode")
    if c[1] == u[1] or u[1] == b[1]:
        return (mode, c[1])
    if c[1] == b[1]:
        return (mode, u[1])
    return (mode, write_blob(merge_content(path, blob(b[1]), blob(c[1]), blob(u[1]))))


def verify_protection(files):
    manifest = read_json(files, PROTECTED)
    for p, expected in manifest.items():
        require(p in files and hashlib.sha256(blob(files[p][1])).hexdigest() == expected,
                "Protected baseline changed without review: " + p)
    return manifest


def snapshot(main, upstream):
    files = tree(main)
    verify_protection(files)
    active = state(files)
    upstream_tree = tree(upstream)
    for p in list(files):
        if p.startswith(UPSTREAM_DIR):
            del files[p]
    files.update({UPSTREAM_DIR + p: e for p, e in upstream_tree.items()})
    put(files, REVISION, json_bytes({
        "commit": upstream, "tree": git("rev-parse", upstream + "^{tree}").decode().strip()
    }))
    count = capture(files, active, main)
    result = make_tree(files)
    expected = git("rev-parse", upstream + "^{tree}").decode().strip()
    require(git("rev-parse", result + ":Upstream/CarWithin").decode().strip() == expected,
            "Snapshot differs from exact upstream tree")
    previous = git("rev-parse", main + "^{tree}").decode().strip()
    candidate = main if result == previous else commit(result, [main],
        "Capture Axilane overlay and mirror CarWithin " + upstream[:12])
    print("Captured", count, "custom changes; mirrored", len(upstream_tree), "files", file=os.sys.stderr)
    return candidate


def assemble(main, upstream, report):
    files = tree(main)
    manifest = verify_protection(files)
    active = state(files)
    old, custom = restore_custom(files, active)
    upstream_files = root_files(tree(upstream))
    brand_paths = blob(files["Tools/axilane-brand-paths.txt"][1]).decode().splitlines()
    brand_paths = [p.strip().rstrip("/") for p in brand_paths if p.strip()]
    result = {p: e for p, e in files.items() if control(p)}
    failures, combined = [], []
    for p in sorted(old.keys() | custom.keys() | upstream_files.keys()):
        b, c, u = old.get(p), custom.get(p), upstream_files.get(p)
        try:
            value = resolve_path(p, b, c, u, brand_paths)
            if value is not None:
                result[p] = value
            if b != c and b != u and c != u:
                combined.append(p)
        except (Overlap, ValueError, UnicodeError, plistlib.InvalidFileException) as exc:
            failures.append({"path": p, "reason": str(exc)})
    Path(report).write_bytes(json_bytes({
        "base": active, "target": upstream, "combinedPaths": combined,
        "unresolved": failures, "status": "blocked" if failures else "assembled"
    }))
    if failures:
        for failure in failures:
            print(f"OVERLAP: {failure['path']}: {failure['reason']}", file=os.sys.stderr)
        raise SystemExit("Integration blocked; exact upstream mirror and Axilane overlay are intact.")
    # Re-hash only successfully integrated protected source; never hide baseline drift.
    for p in manifest:
        require(p in result, "Protected path would disappear: " + p)
        if result[p] != files[p]:
            require(not control(p) and not product_owned(p, brand_paths),
                    "Independent protected file would change: " + p)
            manifest[p] = hashlib.sha256(blob(result[p][1])).hexdigest()
    put(result, PROTECTED, json_bytes(manifest))
    materialized = make_tree(result)
    capture(result, upstream, materialized)
    return commit(make_tree(result), [main, upstream],
                  "Materialize Axilane overlay on CarWithin " + upstream[:12])


def finalize(candidate):
    # Called after the existing Xcode generator has run and its output is staged.
    old = tree(candidate)
    staged = git("write-tree").decode().strip()
    files = tree(staged)
    differences = [p for p in old.keys() | files.keys() if old.get(p) != files.get(p)]
    require(all(p.startswith("Axilane.xcodeproj/") for p in differences),
            "Unexpected generated-project changes")
    if not differences:
        return candidate
    capture(files, state(old), staged)
    return commit(make_tree(files), [candidate], "Regenerate Axilane Xcode project references")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    for name in ("snapshot", "assemble"):
        p = sub.add_parser(name)
        p.add_argument("--main", required=True, type=rev)
        p.add_argument("--upstream", required=True, type=rev)
        if name == "assemble":
            p.add_argument("--report", required=True)
    p = sub.add_parser("finalize")
    p.add_argument("--candidate", required=True, type=rev)
    args = parser.parse_args()
    if args.command == "snapshot":
        print(snapshot(args.main, args.upstream))
    elif args.command == "assemble":
        print(assemble(args.main, args.upstream, args.report))
    else:
        print(finalize(args.candidate))


if __name__ == "__main__":
    main()
