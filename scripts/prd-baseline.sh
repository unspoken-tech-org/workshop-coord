#!/usr/bin/env bash
set -euo pipefail

# Prints the "Baseline versions" line for a PRD header (PRD_TEMPLATE.md):
# latest tag, commits ahead of it, and the full SHA of origin/main HEAD per repo.
# Always reads origin/main after fetching tags — the local main is often behind.
# Usage:
#   bash workshop-coord/scripts/prd-baseline.sh [repo ...]
#   (default repos: workshop_rest_api flutter-workshop-front)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="${WS_ROOT_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"

if [ "$#" -gt 0 ]; then
  REPOS=("$@")
else
  REPOS=(workshop_rest_api flutter-workshop-front)
fi

parts=()
for repo in "${REPOS[@]}"; do
  dir="$ROOT_DIR/$repo"
  if ! git -C "$dir" rev-parse --git-dir >/dev/null 2>&1; then
    echo "error: $dir is not a git repository" >&2
    exit 1
  fi
  git -C "$dir" fetch --quiet --tags origin main
  sha="$(git -C "$dir" rev-parse origin/main)"
  date="$(git -C "$dir" log -1 --format=%cs origin/main)"
  if tag="$(git -C "$dir" describe --tags --abbrev=0 origin/main 2>/dev/null)"; then
    ahead="$(git -C "$dir" rev-list --count "$tag..origin/main")"
    parts+=("\`$repo\` $tag (+$ahead commits) — main HEAD \`$sha\` ($date)")
  else
    parts+=("\`$repo\` sem tag — main HEAD \`$sha\` ($date)")
  fi
done

line="- **Baseline versions:** "
for i in "${!parts[@]}"; do
  [ "$i" -gt 0 ] && line+="; "
  line+="${parts[$i]}"
done
echo "$line"
