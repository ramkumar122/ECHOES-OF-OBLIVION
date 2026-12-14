# ARCHITECTURE.md — ECHOES OF OBLIVION

Owner: engine-agent. Godot 4.8.stable, GDScript only (native deferred, see below).

## Layout
`assets/` art/audio (art-audio) · `scenes/{player,enemies,bosses,ui,cinematics,chapters}` · `scripts/<area>/` · `resources/` tuning and data `.tres` · `tools/{build,benchmarks}` · `tests/` · `docs/`.
Main scene: `res://scenes/ui/main_menu.tscn`. Scene changes use `get_tree().change_scene_to_file()`; no loader autoload until streaming is needed.

## Autoloads
| Name | Script | Purpose |
|---|---|---|
| `PerfOverlay` | `scripts/core/perf_overlay.gd` | CanvasLayer (layer 128) built in code. Hidden by default; action `toggle_perf_overlay` (F3) toggles. Shows FPS, frame ms (`Performance.TIME_PROCESS`), draw calls, static and video memory MB. Text refreshed at 4 Hz; `_process` is disabled while hidden. |

No signals or typed APIs are exposed yet. Active-enemy count is a Phase 2 follow-up.

## Input actions (project.godot)
Stick deadzone 0.2; others 0.5. Mouse look is read from `InputEventMouseMotion` in code.
| Action | Keyboard | Controller |
|---|---|---|
| move_forward / move_back | W / S | left stick Y -/+ (axis 1) |
| move_left / move_right | A / D | left stick X -/+ (axis 0) |
| look_left / look_right | — | right stick X -/+ (axis 2) |
| look_up / look_down | — | right stick Y -/+ (axis 3) |
| jump | Space | A (0) |
| sprint | Left Shift | L3 (7) |
| crouch | C, Left Ctrl | B (1) |
| walk | Left Alt | partial tilt, in code |
| pause | Escape | Start (6) |
| toggle_perf_overlay | F3 | — |

## Physics layers (3D)
1 world, 2 player, 3 enemy, 4 interactable, 5 projectile, 6 hitbox, 7 hurtbox, 8 trigger. Camera SpringArm collides with layer 1 only.

## Renderer
`rendering/renderer/rendering_method="forward_plus"` (Metal on macOS), `rendering_method.mobile="mobile"`. Fallback: `rendering/rendering_device/fallback_to_opengl3=true` (the 4.8 setting name, confirmed in the binary) lets the Compatibility/OpenGL3 renderer start where RenderingDevice is unsupported. Window 1920x1080 windowed. Graphics presets (Low..Ultra) are Phase 2.

## Native (GDExtension): deferred
No `native/`. SCons is not installed and the user declined installing it. No profiling evidence of a GDScript bottleneck exists yet. When one does, record it here and ask the user to install SCons.

## Tests
`godot --headless --path . -s res://tests/run_tests.gd` (runner by qa-agent).
