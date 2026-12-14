# TEST_REPORT

## Phase 1 close, QA-2 (2026-12-14)
Commit: none yet (repo has no commits). Godot 4.8.stable.official.6b1d9928d, macOS 27.2.1, Apple M4.

### Commands run
| Command | Result |
|---|---|
| `godot --headless --path . --editor --quit` | exit 0, no "error"/"warning" lines in output |
| `godot --headless --path . --quit-after 300` (main menu) | exit 0, no errors/warnings |
| `godot --headless --path . res://scenes/chapters/ch01_lab/ch01_lab.tscn --quit-after 300` | exit 0, no errors/warnings |
| `godot --headless --path . -s res://tests/run_tests.gd` | **13 passed, 0 failed**, exit 0 |
| `godot --path . --windowed --resolution 1920x1080 -s res://tools/benchmarks/bench_lab.gd` | graphical; see PERFORMANCE.md |

Native build (SCons): not run. SCons is not installed and there is no native code yet.

### Suite (13 tests)
- test_project.gd (3): input actions, physics layer names, PerfOverlay autoload.
- test_stamina.gd (4): drain, exhaustion lockout, regen delay, clamp.
- test_scenes.gd (2): main menu instantiates and Continue is disabled with no saves; lab instantiates, player on layer 2, SpringArm mask = layer 1, env scene instanced with WorldEnvironment.
- test_player.gd (4): move_forward goes toward -Z; jump rises over 1 m then lands; sprint drains stamina; crouch inside duct (z -18) cannot stand, outside it can.
Player tests use `Input.action_press` over physics frames; crouch is sent through `Input.parse_input_event` because it is handled in `_unhandled_input`.

### Failures / defects
None found in game code. One test bug fixed while writing (crouch driven by action_press never reached `_unhandled_input`).

### Headless vs graphical
- Headless: everything above except the benchmark.
- Graphical: only the 1920x1080 benchmark run and one screenshot (`tools/benchmarks/lab_screenshot.png`, mid-run, camera turned toward a wall; scene is dark and blue with the player capsule and HUD stamina bar visible). No interactive play was done. Mouse/controller feel, animation and camera behavior are unjudged.

### Not covered yet
Damage, health, cooldowns, inventory, equipment, XP, quests, decisions, endings, save/restore, checkpoints and transitions do not exist yet. Edge cases not run: falling out of bounds (no kill plane), controller disconnect, resolution change, pause-to-menu in a test.

### Manual playtest checklist (user)
Run `godot --path /Users/rammeenavalli/game` and New Game.
- [ ] Mouse look: smooth, no drift, sensitivity feels right, pitch stops at floor/sky limits.
- [ ] Controller: move and look sticks, deadzone, no drift at rest; light stick tilt walks, full tilt runs; unplug mid-play and check nothing breaks.
- [ ] Camera: over-the-shoulder offset is comfortable; arm shortens against walls instead of clipping; no jitter while moving.
- [ ] Movement: acceleration and turning of the model feel responsive.
- [ ] Jump onto each of the 4 crates (0.8 m); tap vs hold; jump just after walking off an edge (coyote).
- [ ] Sprint: speed-up, stamina bar drains and refills, locked out after emptying until ~30%.
- [ ] Crouch (toggle): go through the corridor duct (z -16 to -20); you cannot stand up under it; stand up again after it.
- [ ] Walk to the end of the corridor (closed at z -28); no way to fall out of the level.
- [ ] F3 toggles the perf overlay; values look sane.
- [ ] Pause key returns to the main menu; New Game works again; Continue is greyed out; Exit quits.
- [ ] Lighting: the lab is quite dark in the screenshot; judge whether the red pulse and blue key lights read well.
