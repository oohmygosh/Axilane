#!/usr/bin/env bash
set -euo pipefail
[[ "$GITHUB_REPOSITORY" == "oooooohmygad/Axilane" && "$GITHUB_REF" == "refs/heads/main" ]] || exit 1
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
base=$(git rev-parse HEAD)
test "$(git ls-remote origin refs/heads/main | cut -f1)" = "$base"
git fetch --no-tags https://github.com/xmz28/CarWithin.git refs/heads/main
upstream=$(git rev-parse FETCH_HEAD)
python3 Tools/verify_public.py --history "$upstream"
python3 Tools/verify_public.py --tree "$upstream"
snapshot=$(python3 Axilane/Sync/mirror.py "$base" "$upstream")
python3 Tools/verify_public.py --tree "$snapshot"
python3 Tools/verify_public.py --history "$snapshot"
# Only the immutable upstream snapshot may change. Never replay or merge product files.
git push --atomic origin "$upstream:refs/heads/upstream-sync" "$snapshot:refs/heads/main"
printf 'Mirrored CarWithin %s; independent product trees untouched\n' "$upstream" >> "$GITHUB_STEP_SUMMARY"
