#!/usr/bin/env bash
set -euo pipefail

# Lean deterministic CLI for Plane (WorkshopEletroluk / WORKS).
# Avoids spawning LLM subagents for routine Plane reads and state/label/comment updates.
#
# Auth: reads PLANE_PAT (or PLANE_API_KEY) from env, or falls back to ~/.config/workshop/plane.env
#       (file with `export PLANE_PAT=...` / `PLANE_API_KEY=...`, chmod 600).
#
# Usage:
#   plane.sh item WORKS-12
#   plane.sh list-module <module-id-or-name>
#   plane.sh list-ready <module-id-or-name>
#   plane.sh set-state WORKS-12 "In Progress"
#   plane.sh start WORKS-12 [WORKS-13 ...]
#   plane.sh add-label WORKS-12 "pi:deepseek-v4.1"
#   plane.sh comment WORKS-12 "text or -"  (reads stdin when '-')

if [[ -z "${PLANE_API_KEY:-}" && -n "${PLANE_PAT:-}" ]]; then
  export PLANE_API_KEY="$PLANE_PAT"
fi

CONFIG_FILE="${PLANE_ENV_FILE:-$HOME/.config/workshop/plane.env}"
if [[ -z "${PLANE_API_KEY:-}" && -f "$CONFIG_FILE" ]]; then
  while IFS= read -r line; do
    line="${line#export }"
    if [[ "$line" =~ ^(PLANE_PAT|PLANE_API_KEY)=(.+)$ ]]; then
      val="${BASH_REMATCH[2]}"
      val="${val%\"}"
      val="${val#\"}"
      val="${val%\'}"
      val="${val#\'}"
      export PLANE_API_KEY="$val"
      break
    fi
  done < "$CONFIG_FILE"
fi

if [[ -z "${PLANE_API_KEY:-}" ]]; then
  echo "error: PLANE_PAT / PLANE_API_KEY not set. Export PLANE_PAT or store it in $CONFIG_FILE (chmod 600)." >&2
  exit 1
fi

export PLANE_API="${PLANE_API:-https://api.plane.so/api/v1}"
export PLANE_WORKSPACE="${PLANE_WORKSPACE:-workshopeletroluk}"
export PLANE_PROJECT_ID="${PLANE_PROJECT_ID:-55acb764-0202-4375-b7bd-6a3de111a42b}"

python3 - "$@" <<'PY'
import html
import json
import os
import sys
import urllib.error
import urllib.request

API = os.environ["PLANE_API"].rstrip("/")
WS = os.environ["PLANE_WORKSPACE"]
PROJ = os.environ["PLANE_PROJECT_ID"]
KEY = os.environ["PLANE_API_KEY"]
BASE = f"/workspaces/{WS}/projects/{PROJ}"


def req(method, path, body=None):
    url = f"{API}{path}"
    data = None
    headers = {"X-API-Key": KEY, "Accept": "application/json"}
    if body is not None:
        data = json.dumps(body).encode("utf-8")
        headers["Content-Type"] = "application/json"
    r = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(r, timeout=30) as resp:
            raw = resp.read().decode("utf-8")
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", errors="replace")[:300]
        sys.stderr.write(f"error: Plane API {method} {path} -> HTTP {e.code}: {detail}\n")
        sys.exit(1)


def results(payload):
    if isinstance(payload, dict) and "results" in payload:
        return payload["results"]
    return payload if isinstance(payload, list) else []


def get_states():
    return {s["id"]: s["name"] for s in results(req("GET", f"{BASE}/states/"))}


def get_state_id(name):
    for s in results(req("GET", f"{BASE}/states/")):
        if s["name"].lower() == name.lower():
            return s["id"]
    sys.stderr.write(f"error: state '{name}' not found\n")
    sys.exit(1)


def get_labels():
    return {l["id"]: l["name"] for l in results(req("GET", f"{BASE}/labels/"))}


def ensure_label_id(name):
    for l in results(req("GET", f"{BASE}/labels/")):
        if l["name"].lower() == name.lower():
            return l["id"]
    created = req("POST", f"{BASE}/labels/", {"name": name, "color": "#64748b"})
    return created["id"]


def get_issue_by_key(key):
    key = key.upper()
    return req("GET", f"/workspaces/{WS}/issues/{key}/")


def resolve_module_id(target):
    mods = results(req("GET", f"{BASE}/modules/"))
    for m in mods:
        if m["id"] == target or m["name"].lower() == target.lower():
            return m["id"], m["name"]
    for m in mods:
        if target.lower() in m["name"].lower():
            return m["id"], m["name"]
    sys.stderr.write(f"error: module '{target}' not found\n")
    sys.exit(1)


def to_html(text):
    if text.lstrip().startswith("<"):
        return text
    lines = [html.escape(l) for l in text.splitlines()]
    return "<p>" + "<br/>".join(lines) + "</p>"


def cmd_item(args):
    if len(args) != 1:
        sys.exit("usage: plane.sh item WORKS-<id>")
    issue = get_issue_by_key(args[0])
    states = get_states()
    labels = get_labels()
    st = states.get(issue.get("state"), issue.get("state"))
    lbls = [labels.get(l["id"] if isinstance(l, dict) else l, str(l)) for l in (issue.get("labels") or [])]
    print(f"{args[0].upper()} | {st} | {issue.get('name')}")
    print(f"id={issue.get('id')} priority={issue.get('priority')} labels={','.join(lbls) or 'none'}")
    desc = (issue.get("description_stripped") or "").strip()
    if desc:
        print("---\n" + desc[:1500])


def cmd_list_module(args, ready_only=False):
    if len(args) != 1:
        sys.exit("usage: plane.sh list-module|list-ready <module-id-or-name>")
    mod_id, mod_name = resolve_module_id(args[0])
    states = get_states()
    labels = get_labels()
    items = results(req("GET", f"{BASE}/modules/{mod_id}/module-issues/"))
    print(f"# Module: {mod_name} ({mod_id})")
    shown = 0
    for row in items:
        issue = row.get("issue_detail") or row
        seq = issue.get("sequence_id")
        st_id = issue.get("state")
        st = states.get(st_id, str(st_id))
        if ready_only and st.lower() != "todo":
            continue
        lbls = [labels.get(l["id"] if isinstance(l, dict) else l, str(l)) for l in (issue.get("labels") or [])]
        print(f"WORKS-{seq} | {st} | [{','.join(lbls)}] | {issue.get('name')}")
        shown += 1
    if shown == 0:
        print("(none)")


def cmd_set_state(args):
    if len(args) != 2:
        sys.exit('usage: plane.sh set-state WORKS-<id> "<StateName>"')
    key, state_name = args[0].upper(), args[1]
    issue = get_issue_by_key(key)
    st_id = get_state_id(state_name)
    req("PATCH", f"{BASE}/issues/{issue['id']}/", {"state": st_id})
    print(f"OK: {key} -> {state_name}")


def cmd_start(args):
    if not args:
        sys.exit("usage: plane.sh start WORKS-<id> [WORKS-<id2> ...]")
    st_id = get_state_id("In Progress")
    for raw in args:
        key = raw.upper()
        issue = get_issue_by_key(key)
        req("PATCH", f"{BASE}/issues/{issue['id']}/", {"state": st_id})
        print(f"OK: {key} -> In Progress")


def cmd_add_label(args):
    if len(args) != 2:
        sys.exit('usage: plane.sh add-label WORKS-<id> "<label>"')
    key, label_name = args[0].upper(), args[1]
    issue = get_issue_by_key(key)
    lbl_id = ensure_label_id(label_name)
    existing = [l["id"] if isinstance(l, dict) else l for l in (issue.get("labels") or [])]
    if lbl_id not in existing:
        existing.append(lbl_id)
        req("PATCH", f"{BASE}/issues/{issue['id']}/", {"labels": existing})
    print(f"OK: {key} +label {label_name}")


def cmd_comment(args):
    if len(args) != 2:
        sys.exit('usage: plane.sh comment WORKS-<id> "<text-or-->"')
    key, text = args[0].upper(), args[1]
    if text == "-":
        text = sys.stdin.read()
    issue = get_issue_by_key(key)
    req("POST", f"{BASE}/issues/{issue['id']}/comments/", {"comment_html": to_html(text)})
    print(f"OK: commented on {key}")


def main():
    if len(sys.argv) < 2:
        sys.exit("usage: plane.sh <item|list-module|list-ready|set-state|start|add-label|comment> ...")
    cmd, rest = sys.argv[1], sys.argv[2:]
    dispatch = {
        "item": cmd_item,
        "list-module": lambda a: cmd_list_module(a, ready_only=False),
        "list-ready": lambda a: cmd_list_module(a, ready_only=True),
        "set-state": cmd_set_state,
        "start": cmd_start,
        "add-label": cmd_add_label,
        "comment": cmd_comment,
    }
    if cmd not in dispatch:
        sys.exit(f"unknown command: {cmd}")
    dispatch[cmd](rest)


if __name__ == "__main__":
    main()
PY
