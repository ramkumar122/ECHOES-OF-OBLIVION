# PROGRESS.md — ECHOES OF OBLIVION

Facts only. Owner: game-director (structure, phase status). Every agent appends one dated line to `## Log` per finished task.

## Current phase
**Phase 1 — Foundation: DONE** (2026-12-14). Verified by qa-agent QA-2 (headless import, menu and lab runs with zero errors; suite 13/13 exit 0; 1080p graphical benchmark ~141 FPS vsync on, 13 draw calls) and re-run by the main session (13 passed, 0 failed, exit 0) and the director (same result).
Pending the user: manual feel playtest (TEST_REPORT.md checklist: mouse/controller feel, camera, lighting). Not blocking Phase 2; findings go into the backlog.

**Phase 2 — Gameplay foundation: PLANNED** (2026-12-14, no code yet). Acceptance: in the Ch1 greybox the player can explore, fight enemies, collect items, complete objectives, die, restart from a checkpoint, quit, and reload progress with Continue. Tasks and waves in TASKS.md.

| Phase | Status |
|---|---|
| 1 Foundation | Done (manual feel playtest pending the user) |
| 2 Gameplay foundation | Planned |
| 3 Chapter 1 vertical slice | Not started |
| 4 Chapters 2–12 | Not started |
| 5 Narrative integration + endings | Not started |
| 6 Visual/audio polish | Not started |
| 7 Optimization | Not started |
| 8 Release | Not started |

## Done
Phase 1 (qa-confirmed 2026-12-14):
- ENG-1 project.godot (Forward+ with OpenGL3 fallback, input map, physics layers), PerfOverlay autoload (F3), dir skeleton, ARCHITECTURE.md, README.md.
- QA-1 headless test runner `tests/run_tests.gd` + `tests/lib/test_case.gd`.
- GPL-1 main menu (New Game, Continue disabled, Exit), third-person player (walk/run/sprint+stamina/jump with coyote+buffer/crouch), SpringArm camera (mouse + stick), stamina HUD, ch01_lab CSG greybox (room, corridor, crouch duct, 4 crates).
- ART-1 ch01_lab_env.tscn (AgX, glow, fog, blue key lights, pulsing red lights).
- CRE-1 STORY_BIBLE.md canon + Ch1 11-beat outline (chapter title later restored to "The Awakening", see Log).
- QA-2 scene/player tests, 1080p benchmark, TEST_REPORT.md, PERFORMANCE.md.

## Environment (inspected 2026-12-14)
- macOS 27.2.1, Apple M4 (arm64), 16 GB RAM, 32 GB free disk.
- GPU: Apple M4 8-core, Metal 4. Display 2560x1440.
- Godot 4.8.stable.official (6b1d9928d) at /opt/homebrew/bin/godot (Homebrew cask).
- Apple clang 21, Python 3.14.6, git 2.51.1, cmake, Homebrew.
- Git repo initialized on branch main, no commits yet (main session commits after each verified round).

## Blockers
| Blocker | Impact | Plan |
|---|---|---|
| SCons not installed (user declined for now) | No C++ GDExtension build; `native/` deferred | GDScript only. Ask user to install (`brew install scons` or `pip install scons`) when a profiled bottleneck needs native code. |
| Blender not installed (user declined for now) | No procedural asset pipeline; `tools/asset_generation/` deferred | CSG/primitives greybox; permissive CC0 assets can be sourced later. Must be resolved before Phase 3 art replaces placeholders, or plan uses sourced CC0 assets. |
| Godot export templates not installed | Cannot export builds | Not needed until Phase 8 (or earlier smoke export). Ask user before installing. |

## Log
- 2026-12-14 game-director: created AGENTS.md, TASKS.md, PROGRESS.md, GAME_DESIGN.md; planned Phase 1.
- 2026-12-14 engine-agent: ENG-1 project foundation (project.godot, PerfOverlay autoload, dir skeleton, ARCHITECTURE.md, README.md); verified: --editor --quit only error is missing main_menu.tscn (GPL-1), InputMap/layers/fallback setting checked via script.
- 2026-12-14 qa-agent: QA-1 headless runner (tests/run_tests.gd, tests/lib/test_case.gd, tests/test_project.gd); 3/3 pass, exit 0; forced failure exits 1.
- 2026-12-14 art-audio-agent: ART-1 ch01_lab_env.tscn (AgX, glow, fog + low-density volumetric fog, 5 blue key lights, 2 pulsing red lights via AnimationPlayer), ASSET_MANIFEST.md, LICENSES.md; instantiates with zero errors, --editor --quit only main_menu.tscn error.
- 2026-12-14 gameplay-agent: GPL-1 main menu, player (stamina/jump/crouch), SpringArm camera, HUD stamina bar, ch01_lab greybox + env instance; --editor --quit clean, 7/7 headless tests pass, menu and lab run without errors.
- 2026-12-14 qa-agent: QA-2 closed Phase 1: import/menu/lab clean, tests/test_scenes.gd + test_player.gd added, suite 13/13 exit 0; 1080p bench on M4 ~141 FPS vsync, 13 draw calls (PERFORMANCE.md, TEST_REPORT.md).
- 2026-12-14 creative-agent: CRE-1 STORY_BIBLE.md (world, factions, places, cast, timeline, reveal schedule, flag convention + Ch1 flags, endings A–D) and Ch1 "Cold Start" 11-beat outline in GAME_DESIGN.md; Ch1 renamed Awakening → Cold Start. Docs only, no code.
- 2026-12-14 game-director: Phase 1 marked done (QA-2 + re-run 13/13). Ch1 title restored to "The Awakening" in GAME_DESIGN.md and STORY_BIBLE.md (brief wins; CRE-1 rename reverted). AGENTS.md decisions: titles follow brief, data-format contract before creative data, GameState in engine, Phase 2 combat scope. Phase 2 planned in TASKS.md.
- 2026-12-14 art-audio-agent: ART-2 lab/corridor/hall/end-room relit (ambient+exposure up, red pulse 0.3→4, no volumetric fog), echo_highlight + echo_vision_screen shaders; windowed screenshots checked, zero editor errors. Hall/end-room lights unverified against real GPL-4 geometry.
- 2026-12-14 engine-agent: ENG-2 contract in ARCHITECTURE.md, GameState autoload (flags/inventory/abilities/atomic versioned saves), Damage.compute, input actions fire/reload/interact/echo_vision, isolated test saves; --editor --quit clean, suite 20/20 exit 0, user://saves untouched.
- 2026-12-14 gameplay-agent GPL-2: player health/death/kill plane, energy pistol (pure rules, tres stats), interact/takedown prompt, noise emission, Echo Vision (pure rules + both shaders), pause removed from player; tests/test_combat.gd + test_echo_vision.gd, suite 31/31 at run time, --editor --quit clean. Not verified windowed.
- 2026-12-14 gameplay-agent GPL-3: maintenance drone (drone_logic.gd pure state machine, scene, tuning .tres, sight/LOS/hearing/group alert/takedown/beam), tests/test_drone_ai.gd 9 tests; suite and --editor --quit clean.
- 2026-12-14 creative-agent CRE-2: Ch1 beats revised (sidearm found at beat 6 security post, scarce loud ammo, death → last checkpoint, director note removed); STORY_BIBLE §8 adds `ch01_weapon_found`, `ch01_breakers_on`, widens `ch01_drones_disabled` to gunfire kills; wrote resources/quests/ch01_main.json and resources/dialogues/ch01.json (all required IDs). JSON checked by eye only, python parse not run (no shell in this session).
- 2026-12-14 gameplay-agent GPL-4: interactable/door/story-trigger scripts, quest + chapter-text JSON loaders, HUD (health/ammo/objective/prompt/subtitles/readables/death-retry), pause menu, menu New/Continue via GameState, extended ch01_lab (hall, end room, baked navmesh, checkpoints, 2 drones); --editor --quit clean, suite 52/52 exit 0, windowed lab run no errors.
- 2026-12-14 qa-agent QA-3: Phase 2 closed. Suite 61/61 exit 0 (new: test_flow, test_narrative_data, 2 drone tests); fixed gunfire kills not counted, drones respawning after load, flaky navmesh test, save isolation; hall benchmark with 2 drones ~150-168 FPS at 1080p on M4; old hitch was the bench screenshot; lighting reads magenta (Phase 3 art defect), facing-on-checkpoint logged low. Graphical checks done by screenshots only, no interactive playtest.
