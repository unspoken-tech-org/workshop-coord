#!/usr/bin/env bash
set -euo pipefail

# Deterministic temporary detached worktree helper for Wave Code Review.
# Keeps the main checkout untouched and prevents manual git worktree mistakes.
#
# Usage:
#   wave-integrate.sh up <repo-path> <base-branch> <sub-branch-1> [sub-branch-2 ...]
#   wave-integrate.sh down <repo-path> <worktree-path>

cmd="${1:-}"
case "$cmd" in
  up)
    if [[ "$#" -lt 4 ]]; then
      echo "usage: $0 up <repo-path> <base-branch> <sub-branch-1> [sub-branch-2 ...]" >&2
      exit 2
    fi
    repo="$2"
    base="$3"
    shift 3
    branches=("$@")

    git -C "$repo" fetch --prune --quiet origin || true
    base_ref="origin/$base"
    if ! git -C "$repo" rev-parse --verify --quiet "$base_ref" >/dev/null; then
      base_ref="$base"
    fi
    wt_dir="$(mktemp -d "${TMPDIR:-/tmp}/ws-wave-review-XXXXXX")"
    git -C "$repo" worktree add --quiet --detach "$wt_dir" "$base_ref"

    for br in "${branches[@]}"; do
      ref="$br"
      if ! git -C "$wt_dir" rev-parse --verify --quiet "$ref" >/dev/null; then
        ref="origin/$br"
      fi
      if ! git -C "$wt_dir" merge --no-ff --no-edit "$ref" >/dev/null 2>&1; then
        echo "CONFLICT: merging '$ref' into $base_ref failed." >&2
        git -C "$wt_dir" status --short >&2
        git -C "$wt_dir" merge --abort >/dev/null 2>&1 || true
        git -C "$repo" worktree remove --force "$wt_dir" >/dev/null 2>&1 || true
        exit 1
      fi
    done

    echo "$wt_dir"
    ;;
  down)
    if [[ "$#" -ne 3 ]]; then
      echo "usage: $0 down <repo-path> <worktree-path>" >&2
      exit 2
    fi
    repo="$2"
    wt_dir="$3"
    git -C "$repo" worktree remove --force "$wt_dir" >/dev/null 2>&1 || true
    rm -rf "$wt_dir"
    git -C "$repo" worktree prune
    echo "OK: removed $wt_dir"
    ;;
  *)
    echo "usage: $0 <up|down> ..." >&2
    exit 2
    ;;
esac
