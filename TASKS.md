# TASKS.md — ECHOES OF OBLIVION

Prioritized backlog. Owner: game-director. Agents tick only their own task (`[x]`) and add follow-ups under it. Items leave this file only after qa-agent confirms (finished phases are summarized in PROGRESS.md "Done").

# Phase 2 — Gameplay foundation (round 2, planned 2026-12-14)

**Milestone done-when:** from the main menu, New Game loads the extended Ch1 greybox where the player can: explore (lab → corridor → duct → service hall → end room), read/interact (pod label, ward terminal opens the door), pick up the first weapon and energy cells, fight two maintenance drones (hitscan energy weapon, rear takedown) that patrol, hear, see, search, alert each other and shoot back, die (drone damage or kill plane) and retry from the last checkpoint, pause (resume / restart from checkpoint / quit to menu), see the current objective and subtitles, unlock and use Echo Vision, quit, and Continue from the main menu back to the last checkpoint with flags, items and abilities restored. Headless import/run zero errors; suite exits 0; qa-agent has recorded results and a graphical benchmark of the hall with drones active.

Brief vs CRE-1: the brief's Ch1 "Discover the first weapon" wins over CRE-1's "no weapon this chapter" (AGENTS.md decision). Deferred to the round before Chapter 2: light/heavy melee, block/parry, dodge/roll, lock-on, aim zoom, shoulder switch.

## Dispatch order
| Wave | Tasks (parallel within a wave) | Waits for |
|---|---|---|
| 1 | ENG-2 ∥ ART-2 | — |
| 2 | GPL-2 ∥ GPL-3 ∥ GPL-4 ∥ CRE-2 | ENG-2 (contract + GameState + damage.gd + input actions). ART-2 not required (shader paths are fixed below) |
| 3 | QA-3 (closes round) | all of waves 1–2 |
| 4 | game-director doc update → main session commits | QA-3 |

GPL-2/3/4 are three gameplay-agent instances on disjoint files. They code only against the contract in ARCHITECTURE.md; if the contract cannot work, report it instead of diverging.

## Shared contract draft (ENG-2 writes this into ARCHITECTURE.md; it is binding for wave 2)
**GameState autoload** `scripts/core/game_state.gd` (engine):
- `signal flag_changed(name: String, value)`, `signal inventory_changed(id: String, count: int)`, `signal ability_unlocked(id: String)`.
- `flags: Dictionary` (String → bool|int, names per STORY_BIBLE.md §8), `inventory: Dictionary` (String → int), `abilities: Array[String]`, `scene_path: String`, `checkpoint_id: String` ("" = level default spawn).
- `new_game()` clears all state. `get_flag(name, default = false)`, `set_flag(name, value = true)`, `add_flag(name, delta := 1) -> int`. `add_item(id, n := 1)` (negative allowed, clamps at 0), `item_count(id) -> int`, `has_item(id) -> bool`. `unlock_ability(id)`, `has_ability(id) -> bool`.
- `checkpoint(id: String, scene_path: String) -> bool`: records both, then `save_game(0)`.
- `save_game(slot := 0) -> bool`: `user://saves/slot_<n>.json` (dir from `var save_dir`, overridable by tests), atomic (write `.tmp`, then rename over). JSON: `{"version":1,"saved_at":<unix>,"scene":..,"checkpoint":..,"flags":{},"inventory":{},"abilities":[]}`.
- `has_save(slot := 0) -> bool` (exists, parses, version ≤ current). `load_game(slot := 0) -> bool`: validate, restore state (whole-number JSON floats back to int), `change_scene_to_file(scene)`; on missing/corrupt/newer file return false and leave state untouched.
- Weapon ammo lives in inventory: `energy_pistol` (owned = 1), `energy_cell` (reserve rounds), `energy_pistol_mag` (loaded rounds), so saves need no extra hook.

**Damage:** `scripts/combat/damage.gd` (engine writes this round, gameplay owns after): `static func compute(base: float, armor: float) -> float` = `base * (1 - clamp(armor, 0, 0.9))`. Every damageable node has `take_damage(base: float, source: Node)` and applies `compute` with its own armor. The receiver handles its own health and death.

**Input actions (new):** `fire` LMB / RT (axis 5), `reload` R / Y (button 3), `interact` E / X (button 2), `echo_vision` Q / LB (button 9). `pause` is handled only by the pause menu (GPL-4), never by the player.

**Groups and duck-typed APIs:**
- `player` (GPL-2): `health`, `max_health`, `signal died`, `signal interact_prompt_changed(text: String)` ("" = hide), `crouching` (exists), `stamina` (exists), `is_dead() -> bool`, `take_damage(base, source)`, `has_weapon() -> bool`, `echo_vision` object with `active: bool` and `fraction() -> float`. Reads ammo from GameState inventory.
- `enemy` (GPL-3 drone): `hear_noise(pos: Vector3, radius: float)`, `can_take_down(from: Vector3) -> bool`, `take_down()`, `take_damage(base, source)`, `is_disabled() -> bool`. The player emits noise with `get_tree().call_group("enemy", "hear_noise", pos, radius)` (sprint steps, landing, gunfire; crouch walking makes none).
- `echo_visible` (drones GPL-3, interactables GPL-4): Echo Vision (GPL-2) puts `res://assets/shaders/echo_highlight.gdshader` as `material_overlay` on every MeshInstance3D under these nodes while active, and shows `res://assets/shaders/echo_vision_screen.gdshader` on a full-screen ColorRect (both by ART-2).
- Interactables: physics layer 4, `interact(player)` and `get_prompt() -> String`. The player finds the nearest one in front within ~2 m; a takedown-able enemy takes priority with prompt "Takedown". The `interact` action triggers both.
- `hud` (GPL-4): `play_sequence(seq_id: String)`, `show_readable(readable_id: String)`.

**Narrative data (JSON, creative-authored, loaded by GPL-4's loader):**
- Quest `resources/quests/<quest_id>.json`: `{"id":"ch01_main","title":"The Awakening","objectives":[{"id":"get_up","text":"Get up.","done_flag":"ch01_awake"},{"id":"power","text":"Restore power to the freight lift","done_flag":"ch01_power_restored","counter_flag":"ch01_breakers_on","target":3},{"id":"records","text":"Read what's left.","done_flag":"…","optional":true}]}`. Current objective = first non-optional objective whose `done_flag` is not truthy; counters show " (n/target)". Quest complete when all non-optional are done.
- Chapter text `resources/dialogues/chNN.json`: `{"sequences":{"<seq_id>":[{"speaker":"Kael","text":"What was that.","duration":2.0}]},"readables":{"<readable_id>":{"title":"…","body":"…","flag":"<optional flag set on read>"}}}`. Optional per-line `"audio": "res://…"` (no audio yet). `speaker` "" = none.
- Flags: only names defined in STORY_BIBLE.md §8 (creative adds new ones there first).
- IDs GPL-4 uses in the greybox and CRE-2 must provide: quest `ch01_main`; readables `pod_label`, `ward_terminal`, `crayon_drawing` (flag `frag_ch01_drawing`); sequences `first_flicker`, `weapon_found`, `echo_vision_unlocked`. New flag `ch01_weapon_found`.

## Greybox footprint extension (meters, -Z forward; Phase 1 footprint unchanged)
- Corridor end z = −28 opens into the hall through a 3 m wide, 3 m high doorway (x −1.5..1.5).
- Service hall: x −10..10, z −28..−60, floor y 0, ceiling y 6. Cover 1.0–1.4 m high. Two drone patrol loops. Weapon pickup stand-in at (−8, 0, −31); two energy-cell pickups.
- End room (stand-in for the Mapping Theatre): x −5..5, z −60..−70, ceiling 4, entered by a 3 m doorway at z = −60. Contains the "calibration terminal" that unlocks Echo Vision.
- Lab doorway (z −8) gets a door that opens when `ch01_ward_exited` is set by the ward terminal on top of a crate.
- Kill plane: player dies below y = −20.

---

## [x] ENG-2 — Data contract, GameState, damage formula, input actions (engine-agent) — wave 1
**Files owned:** ARCHITECTURE.md, project.godot, scripts/core/game_state.gd, scripts/combat/damage.gd, tests/test_game_state.gd, tests/run_tests.gd (one change only: point `GameState.save_dir` at an isolated `user://test_saves/` and clear it before tests, so no test touches real saves).
**Inputs:** "Shared contract draft" above, STORY_BIBLE.md §8, AGENTS.md decisions.
**Work:** write the contract into ARCHITECTURE.md (sections: GameState API, save format + versioning, damage, input actions, groups/duck-typed APIs, narrative JSON formats, IDs list). Implement GameState as autoload `GameState` and damage.gd. Make the runner isolate saves (above). Add the four input actions. Keep load split so the read/validate/apply part is testable without changing scene.
**Done-when:** `--editor --quit` zero errors; tests (isolated `save_dir`) pass for: flags set/get/add, inventory clamp, ability unlock, save→read round trip keeps ints as int, no `.tmp` left after save, corrupt file and newer version rejected with state untouched, `has_save` false when missing; damage.gd armor clamp; new input actions exist; a suite run leaves `user://saves/` untouched; full suite exits 0.

## [x] ART-2 — Lab lighting fix, hall + end-room lighting, Echo Vision shaders (art-audio-agent) — wave 1
**Files owned:** scenes/chapters/ch01_lab/ch01_lab_env.tscn, assets/environments/ch01_lab/*, assets/shaders/echo_highlight.gdshader, assets/shaders/echo_vision_screen.gdshader, ASSET_MANIFEST.md.
**Inputs:** footprint above, QA-2 defect "lab reads very dark", tools/benchmarks/lab_screenshot.png.
**Work:** lab readable at 1080p (raise key/ambient/exposure, not flat) with the red emergency pulse clearly visible from the spawn view; corridor and duct not pitch black. Light the hall (cold blue key + red emergency + a few dim amber work lights) and end room (cold, one strong overhead over the terminal) inside the footprint; few shadowed lights. Shaders: `echo_highlight` spatial, unshaded, depth test disabled, additive cyan fresnel rim, `uniform vec4 color`; `echo_vision_screen` canvas_item over `screen_texture`, desaturate + pale cyan tint + vignette, `uniform float strength` 0..1.
**Done-when:** env instantiates headless with zero errors; a windowed screenshot from the spawn view (scratchpad) shows the red pulse and readable room; both shaders compile in a windowed run with no errors; manifest updated.

## [x] GPL-2 — Player combat, health/death, interaction, Echo Vision (gameplay-agent #1) — wave 2
**Files owned:** scripts/movement/*, scenes/player/*, resources/player/*, scripts/combat/* (except damage.gd), resources/weapons/*, scripts/abilities/*, resources/abilities/*, tests/test_combat.gd, tests/test_echo_vision.gd, GAME_DESIGN.md sections "Controls", "Movement & camera tuning", new "Combat & abilities".
**Inputs:** ARCHITECTURE.md contract (ENG-2), GameState, damage.gd, ART-2 shader paths.
**Work:** remove pause handling from player.gd. Player health (tuning .tres), `take_damage`, `died` once, no control while dead, kill plane at y −20. Energy pistol: enabled when `GameState.has_item("energy_pistol")`; hitscan from the camera center (mask world+enemy), stats in resources/weapons/energy_pistol.tres (damage, fire interval, mag size, reload time, range, noise radius); mag/reserve in GameState inventory. Interaction + takedown prompt and action per contract. Noise emission. Echo Vision: pure logic script (energy, drain, regen, cooldown, auto-off at 0) + tuning in resources/abilities/echo_vision.tres; usable only when `GameState.has_ability("echo_vision")`; applies both ART-2 shaders.
**Done-when:** `--editor --quit` zero errors; tests: damage applied via formula, death once at 0, kill plane kills, cannot fire without weapon, fire uses mag, reload moves from reserve, empty mag cannot fire, Echo Vision locked/drain/auto-off/cooldown/regen; full suite exits 0; GAME_DESIGN sections written.

## [x] GPL-3 — Maintenance drone AI (gameplay-agent #2) — wave 2
**Files owned:** scripts/ai/*, scenes/enemies/maintenance_drone.tscn, resources/enemies/*, tests/test_drone_ai.gd, GAME_DESIGN.md new section "Enemies".
**Inputs:** ARCHITECTURE.md contract, GAME_DESIGN.md Ch1 beats 4 and 6, damage.gd.
**Work:** drone scene: CharacterBody3D layer 3 mask 1, groups `enemy` + `echo_visible`, placeholder primitive mesh hovering ~1.6 m, state light (blue patrol, amber suspicious/investigating/searching, red alerted/engaging, off disabled), NavigationAgent3D. Exports: `patrol_path: NodePath` (Node3D whose Marker3D children are a loop), `takedown_flag`, `spotted_flag`. States: Patrol, Suspicious, Investigating, Searching, Alerted, Engaging, Disabled; transition logic in a pure script for tests. Perception: sight cone + range + LOS ray (world layer), crouched player harder to see, suspicion meter; hearing via `hear_noise`. On Alerted: set `spotted_flag`, alert drones within a radius. Engaging: visible telegraph, then hitscan beam with LOS → `player.take_damage`. Health/armor via damage.gd; destroyed or taken down → Disabled (takedown adds 1 to `takedown_flag`). Searching returns to Patrol after a timeout. All numbers in resources/enemies/maintenance_drone.tres.
**Done-when:** `--editor --quit` zero errors; tests for state transitions (see → suspicious → alerted, lose sight → searching → patrol, noise → investigating, takedown only from behind while unaware, damage to 0 → disabled, group alert); drone scene instantiates standalone; full suite exits 0; "Enemies" section written.

## [x] GPL-4 — World interaction, objectives, subtitles, save UI, pause, greybox extension (gameplay-agent #3) — wave 2
**Files owned:** scripts/gameplay/*, scripts/quests/*, scripts/dialogue/*, scripts/ui/*, scenes/ui/*, scenes/chapters/ch01_lab/ch01_lab.tscn, tests/test_quests.gd, tests/test_world.gd, tests/fixtures/gpl4_*, GAME_DESIGN.md new section "Interaction, objectives & saves".
**Inputs:** ARCHITECTURE.md contract, footprint extension above, GAME_DESIGN.md Ch1 beats 1–4, 6–7.
**Work:**
- One generic interactable script (layer 4, group `echo_visible`): exports prompt, readable_id, set_flag, unlock_ability, item_id + count, dialogue_seq; removes itself if its flag is already set on load. One door script (opens when `open_flag` is truthy, also on load). One story trigger (Area3D layer 8, mask 2): set_flag, dialogue_seq, once, `checkpoint_id` (calls `GameState.checkpoint(id, owner.scene_file_path)`; on scene ready, if `GameState.checkpoint_id` matches, moves the player to it).
- JSON loader for quests/chapter text with validation (missing file or id → warning, never a crash); quest tracker for the current objective.
- HUD (extend hud.tscn): health, stamina, ammo + crosshair when armed, Echo Vision energy when unlocked, objective line, interact prompt, subtitles (`play_sequence`), readable panel (`show_readable`), death screen (Retry → `GameState.load_game()`, else reload scene; Quit to menu).
- Pause menu (`pause` action): pauses tree, Resume / Restart from checkpoint / Quit to main menu; mouse visible while open.
- Main menu: New Game → `GameState.new_game()`; Continue enabled iff `GameState.has_save()`, loads it.
- ch01_lab.tscn: footprint extension in CSG on layer 1, NavigationRegion3D for the hall, start checkpoint at spawn (sets `ch01_awake`), pod label readable, ward terminal + lab door, corridor flicker trigger (`first_flicker`, `ch01_first_flicker`), checkpoint after the duct (`ch01_duct_cleared`), crayon drawing readable stand-in in the corridor, weapon pickup (`ch01_weapon_found`, `weapon_found`), two cell pickups, two drone instances (`res://scenes/enemies/maintenance_drone.tscn` by GPL-3; add as your last step, if missing report it, do not create it) with patrol loops and `takedown_flag = ch01_drones_disabled`, `spotted_flag = ch01_spotted`, hall-exit checkpoint (`ch01_drone_hall_cleared`), end-room calibration terminal (`ch01_echo_vision_unlocked`, unlock `echo_vision`, `echo_vision_unlocked`). Quest `res://resources/quests/ch01_main.json`, text `res://resources/dialogues/ch01.json` (CRE-2 writes them in parallel; your tests use fixtures).
**Done-when:** `--editor --quit` zero errors; tests with fixtures: quest current objective/counter/optional/complete, loader rejects malformed data without crashing, door opens on flag and on load, interactable gives item + sets flag + is gone after reload, checkpoint trigger saves and places the player on load, pause menu pauses/resumes, Continue disabled without save and enabled with one; full suite exits 0; section written.
**Follow-ups (GPL-4):** (1) director/creative: allow scene-local pickup flags `pk_chNN_*` in STORY_BIBLE §8, or name another persistence. (2) QA: manual windowed pass of HUD layout, readable panel, pause/death focus, controller. (3) Phase 3: checkpoint restores position only (not yaw); keypad/lift/residue interactions; settings and save-slot UI.

## [x] CRE-2 — Ch1 revision for the first weapon + Ch1 data files (creative-agent) — wave 2
**Files owned:** STORY_BIBLE.md, GAME_DESIGN.md "Chapter narrative beats" (Ch1), resources/quests/ch01_main.json, resources/dialogues/ch01.json.
**Inputs:** ARCHITECTURE.md narrative formats (ENG-2), "IDs" list above, brief: "Chapter 1 — The Awakening … Discover the first weapon".
**Work:** keep the title "The Awakening". Revise the Ch1 beats: the first weapon (in-fiction name; code id stays `energy_pistol`) is found at or before beat 6 so the Phase 2 greybox can hold it; ammo is scarce and gunfire is loud, so stealth and takedowns stay the better choice; fail state = health reaches 0 → last checkpoint. Add `ch01_weapon_found` (and any counter, e.g. `ch01_breakers_on`) to STORY_BIBLE §8. Remove the director note in the Ch1 heading once resolved. Then write the quest (all 11 beats' objectives) and chapter text (every listed ID plus beat barks, readable notes, flyer, Brenn's audio log as a sequence) to the contract. No reveal-schedule violations.
**Done-when:** both JSON files parse (`python3 -c 'import json,sys;json.load(open(sys.argv[1]))' <file>`) and match the format; every required ID exists; every flag used is in STORY_BIBLE §8; beats updated; report lists anything gameplay must change.

## [x] QA-3 — Close Phase 2 (qa-agent) — wave 3
**Files owned:** tests/run_tests.gd, tests/lib/*, tests/test_flow.gd, tests/test_narrative_data.gd, tools/benchmarks/*, TEST_REPORT.md, PERFORMANCE.md; may fix defects in any file (smallest change, record each).
**Inputs:** all wave 1–2 output.
**Work:** import/menu/lab headless runs zero errors. `test_narrative_data.gd`: CRE-2's JSON loads through GPL-4's loader, every flag in it exists in STORY_BIBLE §8 list, every ID the level references exists. `test_flow.gd` (isolated save dir): new game → checkpoint → pick up weapon → die → retry restores pre-death state → Continue path restores flags/items/abilities and checkpoint position. Graphical: benchmark in the service hall with both drones active (FPS, frame time, draw calls, memory), screenshots of the lab spawn view (lighting re-check), the hall, and Echo Vision on. Re-check the 65–101 ms hitch. Update the manual playtest checklist (combat, stealth, Echo Vision, pause, death, Continue).
**Done-when:** suite exits 0; TEST_REPORT.md and PERFORMANCE.md have real results; each acceptance item in the milestone line is marked verified-headless, verified-graphical, or manual-only; every defect fixed or listed below with severity.

---

# Backlog (not assigned)
- Before Chapter 2: light/heavy melee combos, block/parry, dodge/roll, lock-on, aim zoom, shoulder switch. — gameplay
- Settings menu (sensitivity, FOV, volume, subtitles, accessibility, difficulty) + graphics presets Low–Ultra (engine) + audio bus layout (art-audio).
- Manual save slots UI (API already takes a slot). — gameplay
- Placeholder rigged character + AnimationTree from a verified CC0 source (Blender blocked). — art-audio + gameplay
- Perf overlay: active enemy count. — engine
- Weapon/drone/UI sound effects and the M-tune motif. — art-audio (Phase 3)
- Phase 3 Ch1 slice: blockout for beats 5, 7–11; residue replay; keypad; breakers; lockdown timer + lift; cinematics for beats 1, 7, 11 (`docs/cinematics/`, creative); pods, mapping chair, drone model, Echo Vision polish (art).
- Creative-agent follow-up: cinematic scripts for Ch1 beats 1, 7, 11 (Phase 3).
- [x] (done by QA-3) CRE-2 follow-up (gameplay, GPL-3 file): `maintenance_drone.gd` `take_damage` must also `GameState.add_flag(takedown_flag)` when health reaches 0 (STORY_BIBLE §8: `ch01_drones_disabled` counts gunfire kills too).
- CRE-2 follow-up (gameplay, GPL-4 level): optional story hooks in ch01.json — readable `sidearm_rack` at the security post; sequences `thaw` (spawn), `ward_door_open` (ward terminal), `crawlway_drone` (duct), `hall_enter` (hall doorway trigger). Phase 3 beats use `records_wing`, `residue_brenn`, `brenn_log`, `power_restored`, `lockdown`, `surface` and readables `note_intake`, `note_mapping`, `note_continuity`, `protest_flyer`.

## Open defects
- [x] (medium) No kill plane or respawn. Fixed by GPL-2/GPL-4, covered by test_kill_plane and tests/test_flow.gd (QA-3).
- [x] (low) Pause key goes straight to main menu. Fixed by GPL-4 pause menu (test_pause_menu).
- [x] (low) Lab reads very dark. Brighter after ART-2 (see lighting defect below).
- [x] (low) One-off 65–101 ms hitch in the bench window. Cause found by QA-3: the mid-run screenshot PNG save in the bench script, not the game. Bench no longer screenshots inside the measured window.
- [ ] (low) Untested edge cases: controller disconnect, resolution change, missing resources (QA-3 covers missing narrative data).
- [ ] (pending user) Phase 1 manual feel playtest, TEST_REPORT.md checklist.

### Found/fixed in QA-3 (2026-12-14)
- [x] (high) Drone gunfire kills never counted in `ch01_drones_disabled`. Fixed in maintenance_drone.gd (`_disable()`), tests/test_drone_ai.gd::test_gunfire_kill_counts_once.
- [x] (high) Drones disabled before a checkpoint respawned after load. Fixed: new export `persist_flag` (pk_ch01_drone_1/2 in ch01_lab.tscn); a reloaded drone starts disabled and is not recounted. test_disabled_drone_stays_down_after_reload, tests/test_flow.gd.
- [x] (medium) test_navmesh_connects_hall_to_end_room failed about half the runs (navmesh sync race; 4 physics frames too few). Test now waits 15 frames; green on every repeated run after.
- [x] (medium) Suite/bench could touch real user://saves. run_tests.gd now fails if user://saves changes; bench uses user://bench_saves.
- [ ] (low) Checkpoint restores position but not facing (story_trigger.gd moves the player only; camera pivot yaw is whatever the scene default is). Not trivial: needs a facing convention on triggers. → gameplay.
- [ ] (medium, Phase 3 art) Lighting: spawn view and hall read bright magenta/pink with a violet-blue fill, not "cold blue + red emergency". The red pulse light on pale walls/floor blends to pink; floor in the hall is pink. Lower wall/floor albedo or ambient, push the pulse to a deeper red with less energy, keep blue as the key. → ART-3.
- [ ] (low) Weapon/drone placeholders: drone is a black ellipsoid; player model is a capsule with a box (placeholder, known).
- [ ] (low) Hall render cost varies run to run (primitives 4k-43k, draw calls 11-29) when drones fire/light beams; still 140+ FPS, but check if the drone beam/StateLight causes shadow passes (Echo on adds ~10 draw calls). → engine/art if FPS ever matters.
- [ ] (low) Ch1 text wiring: of CRE-2's 13 sequences the lab triggers only weapon_found, echo_vision_unlocked, first_flicker; thaw, ward_door_open, crawlway_drone, hall_enter, records_wing and the readable sidearm_rack are never played (already listed as CRE-2 follow-up for GPL-4). → gameplay Phase 3.
- [ ] (low, director) Flag convention: GPL-4 used scene-local `pk_ch01_cell_1/2`; QA added `pk_ch01_drone_1/2`. They are not in STORY_BIBLE §8; tests allow the `pk_` prefix. Director: add `pk_` (per-scene pickup/enemy persistence, not story, never read by narrative) to the §8 convention table.
- [ ] (low) Death/retry with no checkpoint (before the Start trigger fires, or non-lab scene) just reloads the scene and keeps items/flags in memory. Acceptable now; revisit with chapter select.
- [ ] (low) A headless/windowed run of the lab writes a real `user://saves/slot_0.json` as soon as the player spawns in StartCheckpoint (correct game behaviour). Delete it to reset Continue when testing.
- [ ] (low) Untested: controller disconnect, resolution change during play, interrupted cinematics (no cinematics yet), nav failure beyond the hall-to-end-room path test, repeated interaction on pickups (consume path covered only by flow tests).
