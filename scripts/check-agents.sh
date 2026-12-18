#!/usr/bin/env bash
set -euo pipefail

# Validates AGENTS.md budgets, required structure, CLAUDE.md pointers, doc relative links, and single-source commits.md.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

MAX_LINES="${AGENTS_MAX_LINES:-85}"
MAX_BYTES="${AGENTS_MAX_BYTES:-5000}"

REPOS=(
  "workshop-coord"
  "workshop_rest_api"
  "flutter-workshop-front"
  "workshop-e2e-stack"
  "workshop-infra"
)

CHILD_ROOT_AGENTS=(
  "workshop_rest_api/AGENTS.md"
  "flutter-workshop-front/AGENTS.md"
  "workshop-e2e-stack/AGENTS.md"
  "workshop-infra/AGENTS.md"
)

AGENTS_FILES=(
  "workshop-coord/AGENTS.md"
  "workshop_rest_api/AGENTS.md"
  "workshop_rest_api/.github/workflows/AGENTS.md"
  "flutter-workshop-front/AGENTS.md"
  "workshop-e2e-stack/AGENTS.md"
  "workshop-infra/AGENTS.md"
)

fail=0

check_links() {
  local file="$1"
  python3 - "$file" <<'PY' || return 1
import os, re, sys

path = sys.argv[1]
base_dir = os.path.dirname(path)
text = open(path, encoding="utf-8").read()
# Strip fenced code blocks and inline code
text = re.sub(r"```.*?```", "", text, flags=re.S)
text = re.sub(r"`[^`\n]+`", "", text)
errors = []
for m in re.finditer(r"\[[^\]]+\]\(([^)]+)\)", text):
    target = m.group(1).strip()
    if target.startswith(("http://", "https://", "mailto:", "#")):
        continue
    target = target.split("#", 1)[0]
    if not target:
        continue
    if "planos/" in target or target.endswith("/planos") or target == "planos":
        errors.append(f"forbidden link to legacy 'planos/': '{target}'")
        continue
    resolved = os.path.normpath(os.path.join(base_dir, target))
    if not os.path.exists(resolved):
        errors.append(f"broken link '{target}' -> {resolved}")

if errors:
    for e in errors:
        print(f"FAIL: {path}: {e}")
    sys.exit(1)
PY
}

echo "Checking AGENTS.md budgets (max ${MAX_LINES} lines, ${MAX_BYTES} bytes), structure, and links..."
for rel in "${AGENTS_FILES[@]}"; do
  file="$ROOT_DIR/$rel"
  if [[ ! -f "$file" ]]; then
    echo "FAIL: missing $rel"
    fail=1
    continue
  fi

  lines=$(wc -l < "$file")
  bytes=$(wc -c < "$file")
  if (( lines > MAX_LINES || bytes > MAX_BYTES )); then
    echo "FAIL: $rel exceeds budget (${lines} lines / ${bytes} bytes; limit ${MAX_LINES} lines / ${MAX_BYTES} bytes)"
    fail=1
  else
    echo "OK:   $rel (${lines} lines, ${bytes} bytes)"
  fi

  for section in "## Essential Commands" "## Read On Demand"; do
    if ! grep -Fqx "$section" "$file"; then
      echo "FAIL: $rel missing required section '$section'"
      fail=1
    fi
  done

  check_links "$file" || fail=1
done

echo "Checking required workshop-coord links in child repo AGENTS.md..."
for rel in "${CHILD_ROOT_AGENTS[@]}"; do
  file="$ROOT_DIR/$rel"
  [[ -f "$file" ]] || continue
  for required in "../workshop-coord/GIT_AND_DEPLOY.md" "../workshop-coord/templates/commits.md"; do
    if ! grep -Fq "($required)" "$file"; then
      echo "FAIL: $rel must link to $required"
      fail=1
    fi
  done
  echo "OK:   $rel coord links"
done

echo "Checking CLAUDE.md pointers..."
root_claude="$ROOT_DIR/CLAUDE.md"
if [[ ! -f "$root_claude" ]]; then
  echo "FAIL: missing root CLAUDE.md"
  fail=1
else
  root_content="$(tr -d '[:space:]' < "$root_claude")"
  if [[ "$root_content" != "@AGENTS.md" ]]; then
    echo "FAIL: root CLAUDE.md must contain '@AGENTS.md' (found: '$root_content')"
    fail=1
  else
    echo "OK:   root CLAUDE.md"
  fi
fi
for repo in "${REPOS[@]}"; do
  claude_file="$ROOT_DIR/$repo/CLAUDE.md"
  if [[ ! -f "$claude_file" ]]; then
    echo "FAIL: missing $repo/CLAUDE.md"
    fail=1
    continue
  fi
  content="$(tr -d '[:space:]' < "$claude_file")"
  if [[ "$content" != "@AGENTS.md" ]]; then
    echo "FAIL: $repo/CLAUDE.md must contain '@AGENTS.md' (found: '$content')"
    fail=1
  else
    echo "OK:   $repo/CLAUDE.md"
  fi
done

echo "Checking single-source commits.md..."
if [[ ! -f "$ROOT_DIR/workshop-coord/templates/commits.md" ]]; then
  echo "FAIL: missing workshop-coord/templates/commits.md"
  fail=1
fi
for repo in workshop_rest_api flutter-workshop-front workshop-e2e-stack workshop-infra; do
  if [[ -f "$ROOT_DIR/$repo/instructions/git/commits.md" ]]; then
    echo "FAIL: duplicate $repo/instructions/git/commits.md (point to workshop-coord/templates/commits.md instead)"
    fail=1
  fi
done
echo "OK:   single-source commits.md"

echo "Checking relative links in CONVENTIONS.md, instructions/, docs/, and workshop-coord/..."
DOC_FILES=()
while IFS= read -r f; do
  DOC_FILES+=("$f")
done < <(
  find \
    "$ROOT_DIR/workshop-coord" \
    "$ROOT_DIR/workshop_rest_api/instructions" \
    "$ROOT_DIR/flutter-workshop-front/instructions" \
    "$ROOT_DIR/workshop-e2e-stack/docs" \
    -maxdepth 3 -type f -name "*.md" 2>/dev/null | sort
)
for extra in \
  "$ROOT_DIR/workshop_rest_api/CONVENTIONS.md" \
  "$ROOT_DIR/workshop_rest_api/.github/workflows/CONVENTIONS.md" \
  "$ROOT_DIR/workshop_rest_api/.github/workflows/SKELETON.md" \
  "$ROOT_DIR/flutter-workshop-front/CONVENTIONS.md" \
  "$ROOT_DIR/workshop-e2e-stack/PLANO.md"; do
  [[ -f "$extra" ]] && DOC_FILES+=("$extra")
done

for file in "${DOC_FILES[@]}"; do
  check_links "$file" || fail=1
done
echo "OK:   checked ${#DOC_FILES[@]} documentation files"

if [[ -x "$SCRIPT_DIR/check-mockup-tokens.sh" ]]; then
  echo "Checking ws-mockup-kit.html token sync with flutter-workshop-front..."
  bash "$SCRIPT_DIR/check-mockup-tokens.sh" || fail=1
fi

if (( fail != 0 )); then
  echo "check-agents.sh FAILED"
  exit 1
fi
echo "check-agents.sh PASSED"
