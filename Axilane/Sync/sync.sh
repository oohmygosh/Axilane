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
# Snapshot creation executes only the trusted local overlay engine.
snapshot=$(python3 Axilane/Integration/overlay.py snapshot --main "$base" --upstream "$upstream")
python3 Tools/verify_public.py --tree "$snapshot"
python3 Tools/verify_public.py --history "$snapshot"
# No force-push. Mirror and inventory update together; build-root remains unchanged.
git push --atomic origin "$upstream:refs/heads/upstream-sync" "$snapshot:refs/heads/main"
active=$(git show "$snapshot:Axilane/Integration/overlay-state.json" | python3 -c 'import json,sys;print(json.load(sys.stdin)["integratedUpstream"])')
{
  echo "base=$snapshot"
  echo "upstream=$upstream"
  if [[ "$active" == "$upstream" ]]; then echo "ready=false"; else echo "ready=true"; fi
} >> "$GITHUB_OUTPUT"
printf 'Mirrored CarWithin %s; active product baseline %s\n' "$upstream" "$active" >> "$GITHUB_STEP_SUMMARY"
