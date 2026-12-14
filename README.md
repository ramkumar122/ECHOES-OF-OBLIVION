# Echoes of Oblivion

Third-person sci-fi action-adventure. Godot 4.8, GDScript, offline native desktop (macOS Apple Silicon first).

## Requirements
- Godot 4.8.stable (`brew install --cask godot`; binary `godot` on PATH). No other dependencies.

## Commands (from the repo root)
| Task | Command |
|---|---|
| Open editor / import | `godot --editor --path .` |
| Headless import check | `godot --headless --path . --editor --quit` |
| Run the game | `godot --path .` |
| Run tests | `godot --headless --path . -s res://tests/run_tests.gd` |

In game: F3 toggles the performance overlay (FPS, frame time, draw calls, memory).

## Not available yet
- Native C++ (GDExtension) build: needs SCons, not installed; no native code exists.
- Export: needs Godot export templates (not installed) and `export_presets.cfg` (not yet created).
- Blender asset pipeline: Blender not installed.
