#!/bin/bash
set -euo pipefail
[[ "${GITHUB_REPOSITORY:-}" == oooooohmygad/MotoLink ]] || { echo 'Only MotoLink automation may run this script.'; exit 1; }
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
git fetch --no-tags https://github.com/xmz28/CarWithin.git refs/heads/main:refs/remotes/upstream/main
sha=$(git rev-parse refs/remotes/upstream/main)
short=${sha:0:12}
base=$(git rev-parse HEAD)
# Validate upstream before pushing any ref (including the mirror).
python3 Tools/verify_public.py --history "$sha"
python3 Tools/verify_public.py --tree "$sha"
# Never force-push; upstream history rewrites must be reviewed.
git push origin "$sha:refs/heads/upstream-sync"
if git merge-base --is-ancestor "$sha" HEAD; then echo 'Already integrated'; exit 0; fi
branch="integration/upstream-${short}-${base:0:8}"
# Do not overwrite a reviewed branch or duplicate an existing PR.
if git ls-remote --exit-code --heads origin "refs/heads/$branch" >/dev/null; then
  echo "Candidate already exists: $branch"
else
  git switch -c "$branch"
  if ! git -c core.hooksPath=/dev/null merge --no-ff --no-commit "$sha"; then
    conflicts=$(git diff --name-only --diff-filter=U)
    git merge --abort || true
    printf 'Merge conflict for %s:\n%s\n' "$sha" "$conflicts" >> "$GITHUB_STEP_SUMMARY"
    title="Upstream merge conflict $short (base ${base:0:8})"
    if [[ -z $(gh issue list --state open --search "$title in:title" --json title --jq '.[].title' | grep -Fx "$title" || true) ]]; then
      gh issue create --title "$title" --body "Upstream $sha has conflicts against MotoLink $base. No changes were pushed to main. Resolve on a review branch. Files: $(printf '\n%s' "$conflicts")"
    fi
    exit 1
  fi
  # Keep current brand assets verbatim, even if upstream edits them without conflicts.
  # The file list is read from the trusted main commit, not merged upstream code.
  git show "$base:Tools/motolink-brand-paths.txt" | while IFS= read -r path; do
    [[ -n "$path" ]] || continue
    git restore --source="$base" --staged --worktree -- "$path"
  done
  # Check the merged index before creating any candidate commit.
  git show "$base:Tools/verify_public.py" | python3 - --index
  git commit -m "Merge CarWithin upstream $short for review"
  git show "$base:Tools/verify_public.py" | python3 - --tree HEAD
  git show "$base:Tools/verify_public.py" | python3 - --history HEAD
  git push origin "HEAD:refs/heads/$branch"
fi
if [[ -z $(gh pr list --state all --head "$branch" --base main --json number --jq '.[].number') ]]; then
  gh pr create --base main --head "$branch" --title "Sync CarWithin $short" --body "Automatic candidate only; do not merge until build/tests and custom code review pass. Upstream $sha; base $base. Brand files are restored from main. Review all changed BMS, video, input, update and workflow code. No release is published automatically."
fi
