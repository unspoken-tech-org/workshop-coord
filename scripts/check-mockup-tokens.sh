#!/usr/bin/env bash
set -euo pipefail

# Checks that CSS custom properties in workshop-coord/templates/ws-mockup-kit.html
# stay in sync with WsColors and WsRadius in flutter-workshop-front/lib/core/design/.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

COLORS_DART="$ROOT_DIR/flutter-workshop-front/lib/core/design/ws_colors.dart"
RADIUS_DART="$ROOT_DIR/flutter-workshop-front/lib/core/design/ws_radius.dart"
KIT_HTML="$ROOT_DIR/workshop-coord/templates/ws-mockup-kit.html"

for f in "$COLORS_DART" "$RADIUS_DART" "$KIT_HTML"; do
  if [[ ! -f "$f" ]]; then
    echo "FAIL: missing $f"
    exit 1
  fi
done

python3 - "$COLORS_DART" "$RADIUS_DART" "$KIT_HTML" <<'PY'
import re, sys

colors_path, radius_path, kit_path = sys.argv[1:4]
colors_text = open(colors_path, encoding="utf-8").read()
radius_text = open(radius_path, encoding="utf-8").read()
kit_text = open(kit_path, encoding="utf-8").read()

def camel_to_kebab(name: str) -> str:
    return re.sub(r"([a-z0-9])([A-Z])", r"\1-\2", name).lower()

# Parse Dart WsColors (opaque 0xFFRRGGBB colors)
dart_colors = {}
for m in re.finditer(r"static const Color (\w+)\s*=\s*Color\(0xFF([0-9A-Fa-f]{6})\);", colors_text):
    dart_colors[camel_to_kebab(m.group(1))] = f"#{m.group(2).upper()}"

# Parse Dart WsRadius
dart_radii = {}
for m in re.finditer(r"static const double (\w+)\s*=\s*([0-9]+(?:\.[0-9]+)?);", radius_text):
    val = m.group(2)
    if val.endswith(".0"):
        val = val[:-2]
    dart_radii[camel_to_kebab(m.group(1))] = f"{val}px"

# Parse CSS custom properties in kit
css_vars = {}
for m in re.finditer(r"--ws-([a-z0-9-]+)\s*:\s*([^;]+);", kit_text):
    css_vars[m.group(1)] = m.group(2).strip()

errors = []
checked = 0

for key, val in css_vars.items():
    if key == "font":
        continue
    if key.startswith("radius-"):
        rkey = key[len("radius-"):]
        if rkey not in dart_radii:
            errors.append(f"--ws-{key}: not found in WsRadius")
        elif val != dart_radii[rkey]:
            errors.append(f"--ws-{key}: kit has '{val}', WsRadius.{rkey} has '{dart_radii[rkey]}'")
        checked += 1
    else:
        if key not in dart_colors:
            errors.append(f"--ws-{key}: not found in WsColors")
        elif val.upper() != dart_colors[key]:
            errors.append(f"--ws-{key}: kit has '{val}', WsColors has '{dart_colors[key]}'")
        checked += 1

if errors:
    for e in errors:
        print(f"FAIL: {e}")
    print("check-mockup-tokens.sh FAILED")
    sys.exit(1)

print(f"OK:   ws-mockup-kit.html matches WsColors/WsRadius ({checked} tokens verified)")
PY
