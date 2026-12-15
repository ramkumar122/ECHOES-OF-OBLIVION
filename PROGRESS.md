# PROGRESS.md — ECHOES OF OBLIVION

Facts only. Owner: game-director (structure, phase status). Every agent appends one dated line to `## Log` per finished task.

## Current phase
**Phase 1 — Foundation: DONE** (2026-12-14, QA-2).
**Phase 2 — Gameplay foundation: DONE** (2026-12-14). QA-3 closed it (suite 61/61, exit 0); main session re-ran 61 passed / 0 failed, exit 0; committed and pushed as f16a4ef. All seven acceptance items (explore, fight, collect, objectives, die, restart from checkpoint, Continue) plus pause and Echo Vision are verified-headless; graphical checks were screenshots + benchmark only. Mouse/controller feel, aim, audio and HUD layout are manual-only, pending the user (TEST_REPORT.md checklist). Chapter 1 is NOT completable yet (stops at the calibration terminal).
**Phase 3 — Chapter 1 vertical slice: PLANNED** (2026-12-14). Waves and tasks in TASKS.md.

| Phase | Status |
|---|---|
| 1 Foundation | Done (manual feel playtest pending the user) |
| 2 Gameplay foundation | Done (manual feel playtest pending the user) |
| 3 Chapter 1 vertical slice | Planned |
| 4 Chapters 2–12 | Not started |
| 5 Narrative integration + endings | Not started |
| 6 Visual/audio polish | Not started |
| 7 Optimization | Not started |
| 8 Release | Not started |

## Done
Phase 1 (qa-confirmed 2026-12-14):
- ENG-1 project.godot (Forward+ with OpenGL3 fallback, input map, physics layers), PerfOverlay autoload (F3), dir skeleton, ARCHITECTURE.md, README.md.
- QA-1 headless test runner `tests/run_tests.gd` + `tests/lib/test_case.gd`.
- GPL-1 main menu, third-person player (walk/run/sprint+stamina/jump with coyote+buffer/crouch), SpringArm camera (mouse + stick), stamina HUD, ch01_lab CSG greybox.
- ART-1 ch01_lab_env.tscn (AgX, glow, fog, blue key lights, pulsing red lights).
- CRE-1 STORY_BIBLE.md canon + Ch1 11-beat outline.
- QA-2 scene/player tests, 1080p benchmark, TEST_REPORT.md, PERFORMANCE.md.

Phase 2 (qa-confirmed 2026-12-14, commit f16a4ef):
- ENG-2 data contract (ARCHITECTURE.md), `GameState` autoload (flags, inventory, abilities, atomic versioned saves, isolated test saves), `Damage.compute`, input actions fire/reload/interact/echo_vision.
- ART-2 relit lab/corridor/hall/end room; echo_highlight + echo_vision_screen shaders.
- GPL-2 player health/death/kill plane, energy pistol (hitscan, mag/reserve/reload, loud), interaction + rear takedown, noise, Echo Vision.
- GPL-3 maintenance drone AI (7 states, sight/hearing/group alert/beam/takedown, tuning .tres).
- GPL-4 interactable/door/story-trigger/checkpoints, quest + chapter-text loaders, HUD (health, ammo, objective, prompt, subtitles, readables, death/retry), pause menu, New/Continue, Ch1 greybox extension (hall, end room, navmesh, 2 drones).
- CRE-2 Ch1 beats revised for the sidearm; ch01_main.json (13 objectives), ch01.json (13 sequences, 8 readables).
- QA-3 test_flow, test_narrative_data; fixed uncounted gunfire kills, drone respawn after load, flaky navmesh test, save isolation; hall benchmark ~150–168 FPS at 1080p.

## Environment (inspected 2026-12-14)
- macOS 27.2.1, Apple M4 (arm64), 16 GB RAM, ~31 GB free disk.
- GPU: Apple M4 8-core, Metal 4. Display 2560x1440.
- Godot 4.8.stable.official (6b1d9928d) at /opt/homebrew/bin/godot; export templates 4.8.stable at ~/Library/Application Support/Godot/export_templates/4.8.stable/ (macos.zip, linux_*, windows_*).
- Blender 5.3.1 at /opt/homebrew/bin/blender (headless Python OK, bpy 5.3.1 / Python 3.13.13).
- SCons 4.11.1 at /opt/homebrew/bin/scons. Apple clang 21, cmake.
- Python 3.14.6, ffmpeg (Homebrew, native `vorbis` encoder available; no oggenc/sox).
- git 2.51.1; repo on main, pushed to origin (github.com/ramkumar122/ECHOES-OF-OBLIVION), last commit f16a4ef.
- Network: ambientCG, Poly Haven API and kenney.nl reachable (HTTP 200) for CC0 downloads.

## Blockers
None open. Resolved 2026-12-14 with the user's approval: Blender installed (procedural pipeline unblocked), SCons installed (GDExtension unblocked), Godot 4.8 export templates installed (exports unblocked). Not planned before Phase 8 (needs the user): macOS code signing and notarization (Apple Developer account).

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
- 2026-12-14 game-director: Phase 2 marked done (QA-3 61/61 + main-session re-run, f16a4ef); `pk_` prefix added to STORY_BIBLE §8; decisions in AGENTS.md (Ch2 sidearm rule, Ch1 three-scene split, Guardian in beat 11, Blender/LOD/architecture, native, audio, settings deferred); blockers cleared (Blender, SCons, export templates); Phase 3 planned in TASKS.md (5 waves).
- 2026-12-14 engine-agent ENG-3: buses + Music autoload + MusicZone (4 s hold, 1.5 s crossfade), PerfOverlay enemy line, export presets + tools/build/export.sh (macOS ad-hoc, Windows, Linux); suite 75/75 exit 0 incl. test_music; macOS .app launched with --quit-after 300 exit 0 (only errors: ENG-4's missing native libs); Windows/Linux exports produced files.
- 2026-12-14 gameplay-agent: GPL-6 AI alert API (`is_alerted`, `enter_search`), stationary sentry drone, Guardian mini-boss (guardian_logic/tuning/scene, weak point, defeated_flag); suite 75/75 exit 0.
- 2026-12-14 art-audio-agent ART-4: 42 SFX WAV + 6 music + 5 ambience OGG synthesized (stdlib, fixed seeds, A-minor M-tune motif, explore/combat share key), loop flags on import, tests/test_audio_assets.gd passes; suite shows 5 failures in test_cinematic/test_components/test_narrative_data (other agents' in-progress work).
- 2026-12-14 gameplay-agent: GPL-5 components: player controls lock + set_facing, cinematic (hold-E skip), trigger/interactable/door additions, keypad + UI, echo_reveal, timed_sequence, lift, HUD countdown/boss bar/hints/skip prompt, Flow.retry reset, chapter_complete; tests test_cinematic (3) + test_components (10) pass; suite 91 pass, 2 fail (test_narrative_data, CRE-3 quest/bible in progress).
- 2026-12-14 engine-agent ENG-4: GDExtension foundation: godot-cpp 10.0.1-stable submodule (api_version 4.8), native/SConstruct, PerceptionMath (cone_contains, points_in_cone), macOS universal debug+release dylibs built, ARCHITECTURE/README updated; editor loads it with 0 errors, tests/test_native.gd 3/3 pass (and skips with the library absent); suite 92 pass, 1 fail (test_narrative_data, CRE-3 in progress).
- 2026-12-14 creative-agent CRE-3: Ch1 beats 1/4/5/7–11 to the Phase 3 footprints (grille bay, records wing, Brenn residue keying 2716, gallery breakers, lockdown + lift crush, gate-hangar perimeter guardian + terrace); STORY_BIBLE adds the guardian, Kael/Brenn looks, `ch01_guardian_defeated`, Ch2-rule `ch01_weapon_found` read-by; quest objective `guardian`; sequences `opening`, `lift_ride`, `guardian_intro/phase2/down`, `breaker_1/2`, `keypad_wrong`; docs/cinematics/ch01_{opening,theatre,surface}.md. JSON not parse-checked (no shell); test_narrative_data needs 13 → 14 objectives.
- 2026-12-14 art-audio-agent ART-3: Blender pipeline (common.py, kit.py, build_all.sh twice -> identical GLB hashes, post_import.gd), ch01_{lab,gallery,surface}_arch.glb to the frozen footprints, 8 CC0 ambientCG PBR sets -> 9 materials, stub gallery/surface env scenes, tests/test_architecture.gd (floor/ceiling AABB, collision rays, UVs, LODs) passes.
- 2026-12-14 art-audio-agent: ART-6 Kael, staff, drone, guardian (damaged, glowing weak point), sidearm (Blender-scripted, rigged, clips per contract) + residue_ghost shader; tests/test_characters.gd; suite 103 pass, exit 0.
- 2026-12-14 gameplay-agent GPL-9: ch01_surface scene on the arch GLB (nav baked, barriers, locker, cell dispenser, Guardian fight wiring with boss music/phase-2 poll/retry reset, gate on defeat + checkpoint, terrace ending cinematic built in code with m_tune stinger, chapter end with rel_aether once); tests/test_ch01_surface.gd (8 tests).
- 2026-12-14 gameplay-agent GPL-8: ch01_gallery scene on the arch GLB (nav baked, 3 drones + sentry with pk_ flags, B1-B3 power script with barks/checkpoint, echo cable runs, Brenn recorder, scarce cells, timed lockdown 43 s with blast doors, ledge lift with crushed chaser drone, exit save for ch01_surface); tests/test_ch01_gallery.gd 9/9; windowed run zero errors; suite has 8 failures in lab-dependent tests from concurrent GPL-7 edits.
- 2026-12-14 art-audio-agent ART-5: 40 Blender props (furniture, tech, doors, industrial, Guardian cover, wall clock 03:12, headrest tray) + 26 ch01_props materials incl. pod_glass_frost, wrappers for pod `open`/ring `wake`/breaker `on`, tests/test_props.gd (5) pass, build_all twice gives identical hashes, windowed contact sheets reviewed; suite 121 pass, 4 fail (test_player, GPL-7 lab rebuild).
- 2026-12-14 gameplay-agent GPL-7: ch01_lab on the arch GLB (nav re-baked), New-Game-only opening ending at ch01_awake + thaw, theatre cinematic via terminal, records wing, hints/barks, grille drone visual, flicker ghosts, Brenn residue + keypad + vault + exit to gallery; tests/test_ch01_lab.gd; suite 134/134 exit 0.
- 2026-12-14 art-audio-agent ART-7: ch01 lab re-lit (magenta fixed: cyan-blue key, deeper weaker red pulse, lower ambient; records wing, grille bay, vault, landing lit) and gallery lit (industrial, catwalk work lights, `Lockdown` animation with red strobes), MusicZone in both env scenes, scalable shadow/fog groups; gallery 1080p 122+ FPS; screenshots reviewed.
- 2026-12-14 gameplay-agent GPL-8b: ch01_gallery props pass (generators, breaker panels with `on` anim, blast doors, lift cage + counterweight, drone_model chaser, cable runs, rails, pipes, signs with Label3D, recorder/cells/debris/crates), nav re-baked, Env/Lockdown stopped on escape; tests/test_ch01_gallery.gd 12 tests; suite 147/147 exit 0; windowed run and 19 gpl8b_ screenshots reviewed.
- 2026-12-14 gameplay-agent GPL-7b: ch01_lab on ART-5/6 props (12 pods, crates/cover, desks, terminals, doors, keypad with lit keys synced to Brenn residue, staff residue ghosts, clock 03:12, drone model), pod open + emitter wake as skip-safe animation tracks, SFX wired, nav re-baked, fixed black overlay on Continue; screenshots gpl7b_*.png; suite 147/147 exit 0.
- 2026-12-14 gameplay-agent GPL-10: Kael model + AnimationTree (loco/crouch speed blends, jump, fall, land, hit, takedown, death) replace the capsule, sidearm on RightHand/Grip with muzzle flash (hidden until owned), implant glow with Echo Vision, player/pistol/echo/footstep SFX, drone model swap with per-state emissive colour + hum/alert/charge/fire/destroyed SFX, UI blips (UiSound), menu MusicZone + Music.stop_all on return to menu; tests/test_player_anim.gd; suite 147/147 exit 0; screenshot gpl10_shot.png reviewed.
- 2026-12-14 gameplay-agent GPL-9b: Guardian model + state-driven clips, weak collider on the animated marker, beam VFX from BeamOrigin, core glow, SFX; ch01_surface props (barriers, cover slab, locker, dispenser, gate, lift cage, debris), nav re-baked for radius 0.8 from colliders; tests (clip mapping, fight-length estimate, props, gate, cover path); screenshots gpl9b_*.png reviewed.
- 2026-12-14 art-audio-agent ART-8: ch01_surface env: night rain sky shader, flickering damaged hangar lights, terrace floodlight + GPU rain + ripple shader, flood plane, Blender skyline GLB (217 dead towers, Signal Spire with 5 s blinking beacon readable at FOV 10), MusicZone + 3D wind; terrace 100 fps at 1080p (M4, vsync off), editor clean, suite 147/147 exit 0.
- 2026-12-14 art-audio-agent ART-9: realistic Kael and Dr. Brenn replace the ART-6 box humanoids (MPFB2/MakeHuman CC0 body, clothes, hair, eyes; Quaternius UAL CC0 clips retargeted to the game_engine rig; SSS skin, alpha-scissor hair/eyes; 31k/30k tris); scripts kael.py, staff.py, _mpfb.py, _retarget.py, _tex.py deterministic; tests/test_characters.gd extended; suite 148/148 exit 0, editor clean, lab 126 fps at 1080p; art9_ screenshots reviewed.
- 2026-12-15 qa-agent QA-4: Phase 3 closed provisionally. scons both targets, build_all x4 (all deterministic except drone/guardian GLB index order), editor clean, suite 157/157 exit 0 (new golden path, per-checkpoint Continue, id coverage, music, error-logger + parse sweep in the runner); fixed UiSound startup errors, boss bar while dormant, stale objectives, scene change inside physics callback, flaky door test; 67 1080p screenshots reviewed, no placeholders; benchmarks 112-120 FPS, hangar 73 FPS (SSR 3.6 ms); play time ~22 min est.; macOS export launched with native dylib, Windows/Linux exported not run.
