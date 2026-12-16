#!/usr/bin/env bash
set -euo pipefail

# Diagnoses (and optionally cleans) the 5 main repo checkouts, worktrees, and local branches.
# Usage:
#   bash workshop-coord/scripts/check-workspace.sh [--fetch] [--clean]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="${WS_ROOT_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
T3_WT_BASE="${T3_WORKTREES_DIR:-$HOME/.t3/worktrees/workshop-fe-be}"

REPOS=(
  "workshop-coord"
  "workshop_rest_api"
  "flutter-workshop-front"
  "workshop-e2e-stack"
  "workshop-infra"
)

DO_FETCH=0
DO_CLEAN=0
DO_SYNC=0

for arg in "$@"; do
  case "$arg" in
    --fetch) DO_FETCH=1 ;;
    --clean) DO_CLEAN=1; DO_FETCH=1 ;;
    --sync) DO_SYNC=1 ;;
    -h|--help)
      echo "Usage: $0 [--fetch] [--clean] | --sync"
      echo "  --fetch  Run git fetch --prune origin in all 5 repos before checking."
      echo "  --clean  Safely remove clean/pushed T3 worktrees, prune metadata, delete merged/gone/t3/* branches, and ff-pull clean main checkouts."
      echo "  --sync   Only fetch and fast-forward each main checkout that is on main with no tracked changes."
      echo "           Deletes nothing. Silent when all are up to date; prints one line per updated or"
      echo "           unsynced repo, and exits 1 if any main checkout is still behind origin/main."
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

if [[ "$DO_SYNC" -eq 1 ]]; then
  sync_fail=0
  for repo in "${REPOS[@]}"; do
    rp="$ROOT_DIR/$repo"
    if ! git -C "$rp" rev-parse --git-dir >/dev/null 2>&1; then
      echo "$repo: NOT SYNCED — not a git repository at $rp"
      sync_fail=1
      continue
    fi
    if ! git -C "$rp" fetch --prune --quiet origin; then
      echo "$repo: NOT SYNCED — git fetch failed"
      sync_fail=1
      continue
    fi
    behind="$(git -C "$rp" rev-list --count main..origin/main 2>/dev/null || echo '?')"
    [[ "$behind" == "0" ]] && continue
    branch="$(git -C "$rp" symbolic-ref --short HEAD 2>/dev/null || echo 'DETACHED')"
    if [[ "$branch" != "main" ]]; then
      echo "$repo: NOT SYNCED — checkout is on '$branch'; local main is $behind behind origin/main (read origin/main explicitly)"
      sync_fail=1
      continue
    fi
    if [[ -n "$(git -C "$rp" status --porcelain --untracked-files=no)" ]]; then
      echo "$repo: NOT SYNCED — main has tracked changes; $behind behind origin/main (read origin/main explicitly)"
      sync_fail=1
      continue
    fi
    before="$(git -C "$rp" rev-parse --short HEAD)"
    if git -C "$rp" merge --ff-only --quiet origin/main >/dev/null 2>&1; then
      echo "$repo: main $before → $(git -C "$rp" rev-parse --short HEAD) (+$behind)"
    else
      echo "$repo: NOT SYNCED — fast-forward failed (local main diverged from origin/main)"
      sync_fail=1
    fi
  done
  exit "$sync_fail"
fi

if [[ "$DO_CLEAN" -eq 1 ]]; then
  echo "==> Cleaning safe T3 worktrees in $T3_WT_BASE ..."
  python3 - "$ROOT_DIR" "$T3_WT_BASE" "${REPOS[@]}" <<'PY'
import pathlib, shutil, subprocess, sys

root = pathlib.Path(sys.argv[1])
wt_base = pathlib.Path(sys.argv[2])
repos = sys.argv[3:]

def run(cmd, cwd):
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)

if wt_base.exists():
    removed = 0
    skipped = []
    for d in sorted(wt_base.iterdir()):
        if not d.is_dir():
            continue
        unsafe = []
        for repo in repos:
            rp = d / repo
            if not rp.exists():
                continue
            st = run(["git", "status", "--porcelain"], rp).stdout.strip()
            if st:
                unsafe.append(f"{repo}:dirty")
                continue
            r = run(["git", "branch", "-r", "--contains", "HEAD"], rp)
            if r.returncode != 0 or not r.stdout.strip():
                unsafe.append(f"{repo}:unpushed")
        if unsafe:
            skipped.append((d.name, unsafe))
            continue
        for repo in repos:
            rp = d / repo
            if rp.exists():
                run(["git", "worktree", "remove", "--force", str(rp)], root / repo)
        shutil.rmtree(d, ignore_errors=True)
        removed += 1
    print(f"Removed {removed} clean/pushed T3 worktree dirs.")
    for name, reasons in skipped:
        print(f"SKIPPED (needs manual review): {name} -> {', '.join(reasons)}")

for repo in repos:
    rp = root / repo
    if not rp.exists():
        continue
    run(["git", "worktree", "prune"], rp)
    run(["git", "fetch", "--prune", "origin"], rp)

    cur = run(["git", "symbolic-ref", "--short", "HEAD"], rp).stdout.strip()
    merged = set(
        b.strip().lstrip("*+ ")
        for b in run(["git", "branch", "--merged", "origin/main"], rp).stdout.splitlines()
        if b.strip()
    )
    active_wt_branches = set()
    for line in run(["git", "worktree", "list", "--porcelain"], rp).stdout.splitlines():
        if line.startswith("branch refs/heads/"):
            active_wt_branches.add(line.removeprefix("branch refs/heads/"))

    deleted = 0
    for line in run(["git", "for-each-ref", "--format=%(refname:short)|%(upstream:track)", "refs/heads"], rp).stdout.splitlines():
        br, track = line.split("|", 1)
        if br in ("main", cur) or br in active_wt_branches:
            continue
        if br in merged or br.startswith("t3/") or track == "[gone]":
            if run(["git", "branch", "-D", br], rp).returncode == 0:
                deleted += 1

    # Fast-forward main if currently on main and no tracked changes
    st_tracked = run(["git", "status", "--porcelain", "--untracked-files=no"], rp).stdout.strip()
    pulled = ""
    if cur == "main" and not st_tracked:
        pr = run(["git", "pull", "--ff-only", "origin", "main"], rp)
        if pr.returncode == 0 and "Already up to date" not in pr.stdout and "Já atualizado" not in pr.stdout:
            pulled = " (ff-pulled main)"
    print(f"{repo}: deleted {deleted} obsolete local branches{pulled}")
PY
elif [[ "$DO_FETCH" -eq 1 ]]; then
  for repo in "${REPOS[@]}"; do
    git -C "$ROOT_DIR/$repo" fetch --prune origin --quiet
  done
fi

fail=0
echo "==> Workspace hygiene check ($ROOT_DIR)"

for repo in "${REPOS[@]}"; do
  rp="$ROOT_DIR/$repo"
  if [[ ! -d "$rp/.git" && ! -f "$rp/.git" ]]; then
    echo "FAIL [$repo]: not a git repository at $rp"
    fail=1
    continue
  fi

  branch="$(git -C "$rp" symbolic-ref --short HEAD 2>/dev/null || echo 'DETACHED')"
  tracked_dirty="$(git -C "$rp" status --porcelain --untracked-files=no | wc -l | tr -d ' ')"
  untracked="$(git -C "$rp" status --porcelain | grep -c '^??' || true)"
  behind="$(git -C "$rp" rev-list --count HEAD..origin/main 2>/dev/null || echo '?')"
  ahead="$(git -C "$rp" rev-list --count origin/main..HEAD 2>/dev/null || echo '?')"
  wt_count="$(git -C "$rp" worktree list | wc -l | tr -d ' ')"
  br_count="$(git -C "$rp" branch | wc -l | tr -d ' ')"

  status="OK"
  notes=()
  if [[ "$branch" != "main" ]]; then
    status="FAIL"
    notes+=("branch=$branch (expected main)")
    fail=1
  fi
  if [[ "$tracked_dirty" -gt 0 ]]; then
    status="FAIL"
    notes+=("tracked_dirty=$tracked_dirty")
    fail=1
  fi
  if [[ "$behind" != "0" ]]; then
    status="FAIL"
    notes+=("behind_origin_main=$behind")
    fail=1
  fi
  if [[ "$ahead" != "0" ]]; then
    notes+=("ahead_origin_main=$ahead")
  fi
  if [[ "$untracked" -gt 0 ]]; then
    notes+=("untracked=$untracked")
  fi
  if [[ "$wt_count" -gt 1 ]]; then
    notes+=("extra_worktrees=$((wt_count - 1))")
  fi

  note_str=""
  if [[ "${#notes[@]}" -gt 0 ]]; then
    note_str=" — $(IFS=', '; echo "${notes[*]}")"
  fi
  echo "$status [$repo]: branch=$branch, worktrees=$wt_count, local_branches=$br_count$note_str"
done

# Verify skill symlinks point to workshop-coord
for link_path in "$ROOT_DIR/.agents/skills/verify-workshop" "$ROOT_DIR/.claude/skills/verify-workshop"; do
  if [[ -L "$link_path" ]]; then
    target="$(readlink -f "$link_path" || true)"
    expected="$(readlink -f "$ROOT_DIR/workshop-coord/skills/verify-workshop")"
    if [[ "$target" != "$expected" ]]; then
      echo "FAIL [symlink]: $link_path -> $target (expected $expected)"
      fail=1
    fi
  elif [[ -e "$link_path" ]]; then
    echo "FAIL [symlink]: $link_path is a physical copy, not a symlink to workshop-coord/skills/verify-workshop"
    fail=1
  fi
done

if [[ "$fail" -ne 0 ]]; then
  echo "Workspace check FAILED. Keep main checkouts clean on main and work in isolated worktrees (or run with --clean)."
  exit 1
fi

echo "Workspace check PASSED."
