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

## Build native
Needs SCons 4.x and Apple clang (Xcode command line tools). From a fresh clone:
```
git submodule update --init
cd native
scons arch=universal target=template_debug
scons arch=universal target=template_release
```
Outputs go to `native/bin/` (gitignored). The first build of each target compiles godot-cpp (about 2.5 min), later builds are incremental. Without the libraries the game still runs; `tests/test_native.gd` skips.

## Run / Export
| Task | Command |
|---|---|
| Export macOS (.app, universal, ad-hoc signed) | `tools/build/export.sh macos` |
| Export Windows / Linux / all | `tools/build/export.sh windows` / `linux` / `all` |
| Launch exported app | `"builds/macos/EchoesOfOblivion.app/Contents/MacOS/Echoes of Oblivion"` (add `--quit-after 300` for a smoke test; exit 0) |

Outputs go to `builds/<platform>/` (gitignored). Needs Godot 4.8 export templates in `~/Library/Application Support/Godot/export_templates/4.8.stable/`. The macOS export copies `native/bin`, so build native code first (see "Build native"). No notarization.

## Not available yet
- Blender asset pipeline: Blender not installed.
