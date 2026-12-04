#!/usr/bin/env python3
"""Reject known private identity paths in Git trees/index and publishable IPA assets."""
import argparse
import subprocess
import sys
import zipfile
from pathlib import PurePosixPath, Path

ROOT = Path.cwd() if __file__ == "<stdin>" else Path(__file__).resolve().parents[1]
DIRS = {'bundledidentity', 'identityimport', '.local', 'offline-mfi', 'mfi', 'xcuserdata'}
SUFFIXES = {'.jks', '.keystore', '.p12', '.p8', '.pk8', '.p7b', '.cer', '.pem', '.key', '.x963', '.mobileprovision', '.provisionprofile'}
NAMES = {'private.x963', 'identity.pk8', 'certificate.p7b', 'leaf.cer'}

def forbidden(name):
    p = PurePosixPath(name.replace('\\', '/').lower())
    return any(x in DIRS or (x.startswith('.env') and x != '.env.example') for x in p.parts) or p.name in NAMES or p.suffix in SUFFIXES

def git(*args):
    return subprocess.check_output(['git', '-C', str(ROOT), *args])

KEEP = "App/BundledIdentity/.gitkeep"

def check(names, allow_marker=False):
    # Never print file contents or key material.
    if any(forbidden(n) for n in names if n and not (allow_marker and n == KEEP)):
        raise SystemExit('Blocked: private identity/credential path found. Nothing may be published until removed from the proposed Git history or IPA.')

def check_marker(ref=None, index=False):
    empty = subprocess.check_output(['git', '-C', str(ROOT), 'hash-object', '--stdin'], input=b'').strip()
    raw = git('ls-files', '--stage', '-z', '--', KEEP) if index else git('ls-tree', '-r', '-z', ref, '--', KEEP)
    for entry in raw.split(b'\0'):
        if not entry:
            continue
        meta, name = entry.split(b'\t', 1)
        fields = meta.split()
        expected = [b'100644', empty, b'0'] if index else [b'100644', b'blob', empty]
        if name != KEEP.encode() or fields != expected:
            raise SystemExit('Blocked: BundledIdentity marker must be an empty regular file.')

def check_ipa(path):
    if path.name.endswith('-local-only.ipa'):
        raise SystemExit('Local-only IPA cannot be published.')
    with zipfile.ZipFile(path) as z:
        check(z.namelist())
        if z.testzip() is not None:
            raise SystemExit('Invalid IPA ZIP')
        for i in z.infolist():
            if (i.external_attr >> 16) & 0o170000 == 0o120000:
                raise SystemExit('Unexpected symlink in public IPA')
    print('Public IPA: known private identity paths absent.')

def main():
    p=argparse.ArgumentParser(description=__doc__)
    g=p.add_mutually_exclusive_group(required=True)
    g.add_argument('--index', action='store_true')
    g.add_argument('--tree')
    g.add_argument('--history', help='Check all reachable history for local-only identity directories and known credential paths')
    g.add_argument('--ipa', type=Path)
    args=p.parse_args()
    if args.ipa is not None:
        check_ipa(args.ipa); return
    if args.index:
        raw=git('ls-files','-z')
    elif args.tree:
        raw=git('ls-tree','-r','--name-only','-z',args.tree)
    else:
        raw=git('log','--full-history','-m','--format=','--name-only','-z',args.history,'--')
    check((n.lstrip('\n') for n in raw.decode('utf-8','surrogateescape').split('\0')), allow_marker=True)
    if args.index:
        check_marker(index=True)
    elif args.tree:
        check_marker(ref=args.tree)
    else:
        check_marker(ref=args.history)
        for commit in set(git('log', '--full-history', '-m', '--format=%H', args.history, '--', KEEP).decode().split()):
            check_marker(ref=commit)
    print('Git identity path check passed.')

if __name__ == '__main__':
    main()
