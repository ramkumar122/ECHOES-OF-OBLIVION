# ARCHITECTURE.md — ECHOES OF OBLIVION

Owner: engine-agent. Godot 4.8.stable, GDScript only (native deferred, see below).

## Layout
`assets/` art/audio (art-audio) · `scenes/{player,enemies,bosses,ui,cinematics,chapters}` · `scripts/<area>/` · `resources/` tuning and data `.tres` · `tools/{build,benchmarks}` · `tests/` · `docs/`.
Main scene: `res://scenes/ui/main_menu.tscn`. Scene changes use `get_tree().change_scene_to_file()`; no loader autoload until streaming is needed.

## Autoloads
| Name | Script | Purpose |
|---|---|---|
| `GameState` | `scripts/core/game_state.gd` | Flags, inventory, abilities, checkpoint, versioned atomic saves. See "GameState" below. |
| `Music` | `scripts/core/music.gd` | Zone music, ambience, override, stingers. See "Audio" below. |
| `PerfOverlay` | `scripts/core/perf_overlay.gd` | CanvasLayer (layer 128) built in code. Hidden by default; action `toggle_perf_overlay` (F3) toggles. Shows FPS, frame ms (`Performance.TIME_PROCESS`), draw calls, static and video memory MB. Text refreshed at 4 Hz; `_process` is disabled while hidden. |

`PerfOverlay` exposes no API. It also shows active enemies (group `enemy`, `process_mode != DISABLED`).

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
| fire | Left mouse button | RT (axis 5) |
| reload | R | Y (3) |
| interact | E | X (2) |
| echo_vision | Q | LB (9) |

`pause` is handled only by the pause menu (GPL-4), never by the player.

## Physics layers (3D)
1 world, 2 player, 3 enemy, 4 interactable, 5 projectile, 6 hitbox, 7 hurtbox, 8 trigger. Camera SpringArm collides with layer 1 only.

## Renderer
`rendering/renderer/rendering_method="forward_plus"` (Metal on macOS), `rendering_method.mobile="mobile"`. Fallback: `rendering/rendering_device/fallback_to_opengl3=true` (the 4.8 setting name, confirmed in the binary) lets the Compatibility/OpenGL3 renderer start where RenderingDevice is unsupported. Window 1920x1080 windowed. Graphics presets (Low..Ultra) are Phase 2.

## Native (GDExtension)
`native/` holds a GDExtension (`echoes_native.gdextension`, entry `echoes_native_init`, `compatibility_minimum = "4.3"`). godot-cpp is a git submodule at `native/godot-cpp`, pinned to tag `10.0.1-stable` (commit `7d69bf214ce5f4bd2a75ce9047f606bdd536e679`). godot-cpp 10.x is versioned independently of Godot, so there is no "4.8" tag; `native/SConstruct` passes `api_version=4.8` (supported by that tag, which bundles `extension_api-4-8.json`). Outputs: `native/bin/libechoes_native.macos.template_{debug,release}.universal.dylib` (plain dylibs, gitignored). The `.gdextension` lists macOS only; Windows/Linux entries are added with those builds.

**`PerceptionMath`** (`native/src/perception_math.*`, registered at SCENE level, not wired into gameplay). Static methods, call as `PerceptionMath.cone_contains(...)`:
- `cone_contains(origin: Vector3, forward: Vector3, cos_half_angle: float, range: float, point: Vector3) -> bool`
- `points_in_cone(origin, forward, cos_half_angle, range, points: PackedVector3Array) -> PackedInt32Array` (indices of points inside, ascending)
Rule, same as `maintenance_drone.gd`: inside iff `|point - origin| <= range` (3D) and the angle between `forward` and the horizontal (y dropped) bearing to the point is `<= half angle`, i.e. `dot(normalize(forward), normalize(flat)) >= cos_half_angle`. A point straight above/below (zero horizontal bearing) counts as inside, as `Vector3.angle_to` gives 0 there. `cos_half_angle = cos(deg_to_rad(fov_deg * 0.5))`. Gameplay code that wants to stay loadable without the library must call by name (`ClassDB.class_call_static`) or guard with `ClassDB.class_exists("PerceptionMath")`; `tests/test_native.gd` does this and skips when the library is missing (the engine still logs one "Can't open dynamic library" error per run in that case).

**Native vs GDScript rule.** GDScript is the source of truth. A native version is added only after a measured hot path (profile in PERFORMANCE.md showing GDScript as the bottleneck: spatial queries over many entities, large simulations, procedural generation), and the GDScript implementation stays as the fallback and as the test oracle until the native one is wired in. `PerceptionMath` is groundwork with no profiling evidence yet.

## Tests
Under `-s` the autoloads are added to `root` only after the script's `_init`, so the runner does `await process_frame` first, then `root.get_node("GameState")`. Test files reach it with `tree.root.get_node("GameState")`; to test logic without touching shared state, instantiate `load("res://scripts/core/game_state.gd").new()` and set its own `save_dir` (see tests/test_game_state.gd). The runner sets the autoload's `save_dir = "user://test_saves"` and clears it, so a suite run never touches `user://saves/`.
`godot --headless --path . -s res://tests/run_tests.gd` (runner by qa-agent).

# Phase 2 contract (binding for wave 2; change only via ENG/director)

## GameState (autoload `GameState`, scripts/core/game_state.gd)
Signals: `flag_changed(name: String, value)`, `inventory_changed(id: String, count: int)`, `ability_unlocked(id: String)`.
State: `flags: Dictionary` (String -> bool|int), `inventory: Dictionary` (String -> int >= 0), `abilities: Array[String]`, `scene_path: String`, `checkpoint_id: String` ("" = level default spawn), `save_dir: String` (default `user://saves`).

| Method | Behaviour |
|---|---|
| `new_game()` | Clears all state. Does not delete save files. |
| `get_flag(name: String, default = false)` | Value or default. |
| `set_flag(name: String, value = true)` | Emits `flag_changed` only if the value changed or the flag is new. |
| `add_flag(name: String, delta: int = 1) -> int` | Counter add (missing = 0); returns new value; emits via `set_flag`. |
| `add_item(id: String, n: int = 1)` | Negative allowed; result clamps at 0; always emits `inventory_changed(id, count)`. |
| `item_count(id) -> int`, `has_item(id) -> bool` | count > 0. |
| `unlock_ability(id: String)`, `has_ability(id: String) -> bool` | Emits `ability_unlocked` once per id. |
| `checkpoint(id: String, scene: String) -> bool` | Sets `checkpoint_id`, `scene_path`, then `save_game(0)`. |
| `save_game(slot: int = 0) -> bool` | Atomic: writes `slot_<n>.json.tmp`, renames over `slot_<n>.json`; false (with warning) on I/O failure, `.tmp` removed. |
| `read_save(slot: int = 0) -> Dictionary` | Parse + validate, no side effects. `{}` if missing, unparsable, wrong shape/types, or `version` < 1 or > 1. Whole-number JSON floats come back as int. |
| `apply_save(d: Dictionary)` | Copies a `read_save` result into state (no scene change). |
| `has_save(slot: int = 0) -> bool` | `not read_save(slot).is_empty()`. |
| `load_game(slot: int = 0) -> bool` | `read_save` then `apply_save`, then `change_scene_to_file(scene_path)` if non-empty. False and state untouched when invalid. |

Save file `user://saves/slot_0.json` (Phase 2 uses slot 0 only):
`{"version":1,"saved_at":<unix int>,"scene":"res://...tscn","checkpoint":"<id>","flags":{"ch01_awake":true,"ch01_drones_disabled":2},"inventory":{"energy_pistol":1,"energy_cell":12},"abilities":["echo_vision"]}`.
Versioning: `SAVE_VERSION = 1`. A newer version is rejected (never partially loaded); a format change bumps the constant and adds a migration in `read_save` for older versions. Flag names are permanent (STORY_BIBLE.md section 8).
Weapon ammo lives in inventory: `energy_pistol` (owned = 1), `energy_cell` (reserve rounds), `energy_pistol_mag` (loaded rounds).
Only `checkpoint()` saves in Phase 2 (and any explicit `save_game`). The scene is reloaded on load, so scene-local nodes must re-derive their state from flags in `_ready`.

## Damage (scripts/combat/damage.gd, `class_name Damage`)
`static func compute(base: float, armor: float) -> float` = `base * (1 - clamp(armor, 0, 0.9))`. Every damageable node has `take_damage(base: float, source: Node)`, applies `Damage.compute` with its own armor and handles its own health and death.

## Groups and duck-typed APIs
- `player` (GPL-2): `health`, `max_health`, `signal died`, `signal interact_prompt_changed(text: String)` ("" = hide), `crouching`, `stamina`, `is_dead() -> bool`, `take_damage(base, source)`, `has_weapon() -> bool`, `echo_vision` object with `active: bool` and `fraction() -> float`. Ammo is read from GameState inventory.
- `enemy` (GPL-3): `hear_noise(pos: Vector3, radius: float)`, `can_take_down(from: Vector3) -> bool`, `take_down()`, `take_damage(base, source)`, `is_disabled() -> bool`. Noise: `get_tree().call_group("enemy", "hear_noise", pos, radius)` (sprint steps, landing, gunfire; crouch walking is silent).
- `echo_visible` (drones, interactables): while Echo Vision is active, GPL-2 sets `res://assets/shaders/echo_highlight.gdshader` as `material_overlay` on every MeshInstance3D under these nodes and shows `res://assets/shaders/echo_vision_screen.gdshader` on a full-screen ColorRect.
- Interactables: physics layer 4, `interact(player)` and `get_prompt() -> String`. Player picks the nearest in front within ~2 m; a takedown-able enemy has priority with prompt "Takedown". Action `interact` triggers both.
- `hud` (GPL-4): `play_sequence(seq_id: String)`, `show_readable(readable_id: String)`.
- Triggers: Area3D layer 8, mask 2.

## Narrative data (JSON, UTF-8, creative-authored, loaded by GPL-4's loader)
Missing file, id or malformed data: loader warns and returns empty, never crashes.

Quest `res://resources/quests/<quest_id>.json`:
```
{"id":"ch01_main","title":"The Awakening","objectives":[
 {"id":"get_up","text":"Get up.","done_flag":"ch01_awake"},
 {"id":"power","text":"Restore power to the freight lift","done_flag":"ch01_power_restored","counter_flag":"ch01_breakers_on","target":3},
 {"id":"records","text":"Read what's left.","done_flag":"frag_ch01_drawing","optional":true}]}
```
Required per objective: `id`, `text`, `done_flag`. Optional: `optional` (bool, default false), `counter_flag` + `target` (both or neither). Current objective = first non-optional objective whose `done_flag` is not truthy; with a counter the HUD shows " (n/target)". Quest complete when all non-optional objectives are done.

Chapter text `res://resources/dialogues/chNN.json`:
```
{"sequences":{"<seq_id>":[{"speaker":"Kael","text":"What was that.","duration":2.0,"audio":"res://..."}]},
 "readables":{"<readable_id>":{"title":"...","body":"...","flag":"<optional flag set on read>"}}}
```
Line: `text` required; `speaker` ("" = none, default ""), `duration` seconds (default 2.0), `audio` optional (none yet). Readable: `title`, `body` required, `flag` optional.

Flags: only names defined in STORY_BIBLE.md section 8 (creative adds new ones there first). New for Ch1: `ch01_weapon_found`, optional counter `ch01_breakers_on`.

IDs the Ch1 greybox uses and CRE-2 must provide: quest `ch01_main`; readables `pod_label`, `ward_terminal`, `crayon_drawing` (flag `frag_ch01_drawing`); sequences `first_flicker`, `weapon_found`, `echo_vision_unlocked`. Inventory ids: `energy_pistol`, `energy_cell`, `energy_pistol_mag`. Ability id: `echo_vision`. Checkpoint ids are free strings chosen by the level (suggested = the flag the checkpoint follows, e.g. `ch01_duct_cleared`).


## Audio (autoload `Music`, scripts/core/music.gd; `MusicZone`, scripts/core/music_zone.gd)
Buses (`res://default_bus_layout.tres`, loaded automatically): Master, Music, Dialogue, Ambience, SFX (all send to Master). Every SFX player sets `bus = "SFX"`.
`Music` API: `play_zone(explore, combat, ambience)`, `override(stream)` / `clear_override()` (boss, cinematics), `stinger(stream)` (one-shot on Music bus), `stop_all()`, `in_combat()`, `state()` ("explore" | "combat" | "override"). Streams should loop themselves; null streams are allowed.
Combat: any node in groups `enemy` or `boss` with `is_alerted() == true`, polled at 4 Hz. Pure helpers `Music.any_alerted(nodes)` and `Music.step_hold(hold, alerted, dt)` (4 s hold, then explore). Crossfade 1.5 s, linear gain per layer moved each frame (no tweens, no allocation); a layer's player stops once silent. `tick(delta, alerted)` is public so tests drive time directly. Music keeps running while the tree is paused.
`MusicZone` (Node; exports `explore`, `combat`, `ambience`) calls `Music.play_zone` in `_ready`; tests in tests/test_music.gd.

## Export
`export_presets.cfg`: "macOS" (universal, ad-hoc signing `codesign=3`, notarization off), "Windows Desktop" (x86_64), "Linux" (x86_64); the last two use `exclude_filter="native/*"` until cross-builds exist (macOS ships `native/`). Templates: `~/Library/Application Support/Godot/export_templates/4.8.stable/`. `tools/build/export.sh <macos|windows|linux|all>` runs `--export-release` into `builds/<platform>/` (gitignored). The macOS binary is `builds/macos/EchoesOfOblivion.app/Contents/MacOS/Echoes of Oblivion` (named from `config/name`). No Developer ID signing or notarization before Phase 8.
