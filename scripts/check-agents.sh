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
if [[ -f "$ROOT_DIR/flutter-workshop-front/patrol_test/AGENTS.md" ]]; then
  AGENTS_FILES+=("flutter-workshop-front/patrol_test/AGENTS.md")
fi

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

echo "Checking ADR anti-conflict hygiene (docs/adr/) and PRD hygiene (workshop-coord/prds/)..."
python3 - "$ROOT_DIR" <<'PY' || fail=1
import os, re, sys

root = sys.argv[1]
repos = ["workshop-coord", "workshop_rest_api", "flutter-workshop-front", "workshop-e2e-stack", "workshop-infra"]
errors = []
warnings = []

for repo in repos:
    adr_dir = os.path.join(root, repo, "docs", "adr")
    if not os.path.isdir(adr_dir):
        continue
    adrs = sorted(f for f in os.listdir(adr_dir) if f.endswith(".md") and f != "INDEX.md")
    if not adrs:
        continue
    index_path = os.path.join(adr_dir, "INDEX.md")
    if not os.path.isfile(index_path):
        errors.append(f"{repo}/docs/adr/: missing INDEX.md (required when ADR files exist)")
        continue
    idx_text = open(index_path, encoding="utf-8").read()
    m_active = re.search(r"##\s+Active\b(.*?)(?:##\s+Historical\b|\Z)", idx_text, re.S)
    active_links = set(re.findall(r"\]\(\./([^)]+\.md)\)", m_active.group(1))) if m_active else set()
    for fname in adrs:
        fpath = os.path.join(adr_dir, fname)
        lines = open(fpath, encoding="utf-8").read().splitlines()
        first_line = lines[0].strip() if lines else ""
        head = "\n".join(lines[:15])
        status_m = re.search(r"^\s*-\s*\*\*Status:\*\*\s*(.+)$", head, re.M)
        status = status_m.group(1).strip() if status_m else ""
        is_retired = status.lower().startswith(("superseded", "deprecated"))
        if fname in active_links and not status.lower().startswith("accepted"):
            errors.append(f"{repo}/docs/adr/{fname}: listed under Active in INDEX.md but Status is '{status or 'missing'}' (must be Accepted)")
        if is_retired:
            if fname in active_links:
                errors.append(f"{repo}/docs/adr/{fname}: retired ADR must be moved from Active to Historical in INDEX.md")
            if not re.match(r"^>\s*\*\*(SUPERSEDED|DEPRECATED)\b", first_line):
                errors.append(f"{repo}/docs/adr/{fname}: retired ADR must start on line 1 with '> **SUPERSEDED ...**' or '> **DEPRECATED ...**'")

prds_dir = os.path.join(root, "workshop-coord", "prds")
if os.path.isdir(prds_dir):
    for slug in sorted(os.listdir(prds_dir)):
        prd_path = os.path.join(prds_dir, slug, "PRD.md")
        if not os.path.isfile(prd_path):
            continue
        lines = open(prd_path, encoding="utf-8").read().splitlines()
        if len(lines) > 200:
            warnings.append(f"workshop-coord/prds/{slug}/PRD.md has {len(lines)} lines (>200; consider splitting large schemas into contract.md)")
        head = "\n".join(lines[:25])
        if re.search(r"^\s*-\s*\*\*Status:\*\*\s*(Closed|Done)\b", head, re.I | re.M):
            mockup_path = os.path.join(prds_dir, slug, "mockup.html")
            if os.path.isfile(mockup_path):
                errors.append(f"workshop-coord/prds/{slug}/mockup.html must be removed when PRD Status is Closed/Done")

for w in warnings:
    print(f"WARN: {w}")
for e in errors:
    print(f"FAIL: {e}")
if errors:
    sys.exit(1)
print("OK:   ADR and PRD hygiene")
PY

if (( fail != 0 )); then
  echo "check-agents.sh FAILED"
  exit 1
fi
echo "check-agents.sh PASSED"
