#!/bin/bash
# Runs every Blender asset script (tools/asset_generation/blender/*/*.py except kit.py), then re-imports in Godot.
# Deterministic: running it twice yields byte-identical GLBs.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BLENDER="${BLENDER:-/opt/homebrew/bin/blender}"
GODOT="${GODOT:-godot}"
python3 -I "$ROOT/tools/asset_generation/make_materials.py"
for f in "$ROOT"/tools/asset_generation/blender/*/*.py; do
  case "$(basename "$f")" in kit.py|_*) continue;; esac
  echo "== $f"
  out=$("$BLENDER" -b -P "$f" 2>&1) || { echo "$out" | tail -20; echo "FAILED: $f"; exit 1; }
  echo "$out" | grep -E "EXPORTED|Traceback" || true
  ! echo "$out" | grep -q Traceback || { echo "$out" | tail -20; exit 1; }
done
# first import creates the .import files; then attach the post-import script to every generated GLB and re-import
"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
for imp in $(find "$ROOT/assets/environments" "$ROOT/assets/characters" -name "*.glb.import" 2>/dev/null); do
  sed -i '' 's|^import_script/path=.*|import_script/path="res://tools/asset_generation/godot/post_import.gd"|' "$imp"
done
"$GODOT" --headless --path "$ROOT" --import 2>&1 | grep -iE "error|warning" || true
shasum -a 256 "$ROOT"/assets/environments/*/architecture/*.glb "$ROOT"/assets/environments/*/props/*.glb "$ROOT"/assets/characters/*/*.glb "$ROOT"/assets/weapons/*/*.glb 2>/dev/null
