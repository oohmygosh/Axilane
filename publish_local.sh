#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $# -le 1 ]] || { echo 'Usage: bash publish_local.sh [public IPA path]' >&2; exit 1; }
repo=oooooohmygad/MotoLink
version=$(python3 Tools/check_release.py)
build=$(python3 Tools/check_release.py --build-number)
ipa="${1:-build/MotoLink-${version}-build${build}-unsigned.ipa}"
[[ -f "$ipa" && "$(basename "$ipa")" == "MotoLink-${version}-build${build}-unsigned.ipa" ]] || { echo 'Public IPA missing or filename/version mismatch.' >&2; exit 1; }
# The manifest tool works independently for local packages. This automated
# public uploader must not accidentally transmit private credentials.
python3 Tools/verify_public.py --ipa "$ipa"
python3 Tools/verify_public.py --index
python3 Tools/verify_public.py --history HEAD
python3 Tools/verify_motolink.py
[[ -z $(git status --porcelain --untracked-files=normal) ]] || { echo 'Commit reviewed source changes first.' >&2; exit 1; }
[[ $(git branch --show-current) == main ]] || { echo 'Publish from main only.' >&2; exit 1; }
sha=$(git rev-parse HEAD)
remote=$(git ls-remote "https://github.com/$repo.git" refs/heads/main | cut -f1)
[[ "$sha" == "$remote" ]] || { echo 'Push reviewed source to main first.' >&2; exit 1; }
command -v gh >/dev/null || { echo 'Install and authenticate GitHub CLI first.' >&2; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 - "$tmp/notes.md" <<'NOTES'
from pathlib import Path
import sys
s=Path('CHANGELOG.md').read_text(); notes=s.split('\n## ',1)[1].split('\n## ',1)[0].split('\n---\n',1)[0]
Path(sys.argv[1]).write_text('## '+notes)
NOTES
python3 Tools/make_ios_update.py "$ipa" --notes "$tmp/notes.md" --output "$tmp/ios-update.json"
python3 - "$tmp/ios-update.json" "$version" "$build" <<'CHECK'
import json,sys
m=json.load(open(sys.argv[1]))
assert m['version']==sys.argv[2] and m['build']==int(sys.argv[3]), 'IPA metadata does not match source'
CHECK
tag="v${version}-build${build}"
echo "Creating draft for $repo: $tag (source $sha). Review before publishing."
gh release create "$tag" "$ipa" "$tmp/ios-update.json" --repo "$repo" --target "$sha" --draft --title "MotoLink $tag" --notes-file "$tmp/notes.md"
