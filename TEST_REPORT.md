# TEST_REPORT

## Phase 3 close, QA-4 (2026-12-15)
Base commit 8fc2899 plus uncommitted waves 3/ART-9/QA-4 changes. Godot 4.8.stable.official.6b1d9928d, macOS (Darwin 27.3), Apple M4.

### Commands run
| Command | Result |
|---|---|
| `cd native && scons arch=universal target=template_debug` / `template_release` | both up to date, dylibs link |
| `tools/asset_generation/build_all.sh` x4 (needs local MPFB + UAL glb, present here) | exit 0. Props, architecture, Kael, staff, sidearm, skyline: identical hashes every run and identical to the committed files. **drone_model.glb and guardian_model.glb differ every run** (JSON identical, index buffer order differs, even with PYTHONHASHSEED=0). Restored both from git; working tree after rebuild == before. |
| `godot --headless --path . --editor --quit` | exit 0, 0 error/warning lines |
| menu, ch01_lab, ch01_gallery, ch01_surface, chapter_complete headless `--quit-after` | zero project errors/warnings (after fix 1). Only exit-time "resources still in use" / "ObjectDB instances leaked" lines remain: a bare project that plays one ogg prints them too (engine audio shutdown); not fixable from project code, filtered in the new test. |
| `godot --headless --path . -s res://tests/run_tests.gd` | **157 passed, 0 failed**, exit 0 (final run). Suite takes ~73 s. |
| `tools/build/export.sh macos` / `windows` / `linux` | all exit 0. macOS .app (286 MB) contains `Contents/Frameworks/libechoes_native.macos.template_release.universal.dylib`; launched with `--quit-after 300` (windowed) and `--headless`: exit 0, no GDExtension errors. Windows/Linux produced .exe/.x86_64 + .pck, **not run**. |
| `qa4_shots.gd` (windowed 1920x1080, 67 screenshots), `qa4_bench.gd` | graphical, see below and PERFORMANCE.md |

### Failures found and fixed (failing test first)
1. Main menu and chapter_complete printed `add_child() failed: parent busy` + `Playback can only happen...` at launch (UiSound from the main scene's _ready). Fix: scripts/ui/ui_sound.gd defers add_child, autoplay. Test: test_qa4_regressions::test_scenes_run_with_no_errors_or_leaks (real child process per scene).
2. HUD boss bar showed while the Guardian was dormant. Fix: scripts/ui/hud.gd requires `is_alerted()`; hides on defeat. Test: test_boss_bar_only_while_guardian_is_active.
3. Objective text stale ("Get up." in gallery/surface when entered without earlier flags). Fix: Quest.current follows the furthest completed objective. Test: test_objective_follows_furthest_progress. The golden path also proves every flag is set in order on the real route.
4. Every exit trigger (lab -> gallery) logged "Removing a CollisionObject during a physics callback". Fix: story_trigger.gd defers change_scene_to_file. Found by the golden path through the new error logger.
5. Runner holes: run_tests.gd now (a) loads every res:// .gd and fails on parse/load errors, (b) installs a Logger and fails any test during which an engine or script error was raised (a SCRIPT ERROR used to leave the test PASS and silently skip the rest of it).
6. Flaky test_components::test_door_open_and_close (tween is real-time, headless frames < 1 ms): now waits 0.3 s.
7. Test isolation: GameState accepts `-- --save-dir=user://x`, so child processes never touch the real save.
Retry with no save (GPL-7 note): decided acceptable. The only no-save moment is the opening (the first checkpoint is saved when it ends); retry then starts a clean New Game, the opening replays and is skippable. Test: test_death_during_the_opening_never_traps_the_player.

### New tests (tests/test_ch01_golden_path.gd 5, tests/test_qa4_regressions.gd 3)
- Golden path: New Game -> opening (pause freezes it, held-E skip) -> ward terminal -> flicker -> duct -> records -> sidearm -> hall -> theatre cinematic (skip) -> residue -> keypad 2716 -> exit trigger -> gallery -> 3 breakers -> lockdown timeout kills -> retry at B3 -> lift -> real scene change to surface -> Guardian dormant/no bar -> fight, die, retry -> defeat -> gate -> ending cinematic skipped -> chapter_complete + save -> Continue lands on chapter_complete. Objectives checked in order at each beat (HUD text vs strict first-undone). Boss music override on/off. Teleporting onto trigger volumes and calling interact() are the only shortcuts; Kael is kept alive by the harness while the Guardian is shot.
- Continue from every checkpoint id found in the three scenes (7): right scene, position (<0.6 m), facing, alive, id kept.
- Every sequence/readable in ch01.json referenced by a scene (and no unknown ids).
- Music explore -> combat -> explore around a real drone alert (MusicZone + Music poll).
- Death during a cinematic, with and without a save.

### Coverage vs the required list
Damage, health/death, cooldowns, inventory, quests, story flags, save/restore, checkpoint recovery (every id), scene transitions, cinematic skip/pause, lockdown fail+retry, boss retry, ending flag/stats: covered. XP/skills, equipment, story decisions, ending selection: no systems exist (rel_aether flag only). Not covered: controller disconnect, resolution change, nav failure beyond the tested paths, falling out of bounds in the gallery/surface scenes (kill plane tested in Phase 2 only).

### Screenshots (graphical, 1920x1080 windowed, M4) reviewed
67 files, 1280 px JPEG copies in tools/benchmarks/qa4/ (qa4_*.jpg; full-res PNGs were in the scratchpad): opening (8), theatre (7), ending (8) cinematics, ward, corridor (+flicker), crawlway, records wing/office, hall entry/mid/security post, theatre, vault antechamber/residue/keypad/landing, gallery (entry, floor, breakers 1-3, catwalks, gap, Brenn office, passage, lockdown x2, shaft, lift start/mid), surface (alcove, hangar, locker, Guardian dormant/fight/phase 2/defeated + close-ups, gate, terrace x2), main menu, chapter_complete. No capsule, ellipsoid, grey CSG shell or box pickup is visible; Kael, Brenn ghost, drones, Guardian, props are real models. Objective text is correct in every scene (gallery "Restore power (0/3)", surface "Get to the surface gate." / "Step outside."); boss bar absent when dormant, present in the fight. Visible issues (all low, logged in TASKS.md): violet tint on the vault landing walls; near-camera rain streaks read as thick sticks in the terrace cinematic; theatre cinematic screen text is huge with a blurry outline; menu and chapter_complete are text on flat black; crawlway camera sits inside the duct ceiling (black band); Guardian and some props are low-poly boxy; dispenser could not be framed in the hangar (prop covered by test_props). Several screenshot oddities (crouching Kael, door not yet open, stale subtitle) are artifacts of the script teleporting and seeking, not game defects.

### Phase 3 milestone items
| Item | Status |
|---|---|
| New Game -> chapter_complete without debug commands | verified-headless (golden path, teleport only in the test). Walking the whole route by hand: manual-only. |
| Skippable opening with subtitles | verified-headless (skip, pause) + verified-graphical (8 frames) |
| 11 beats | verified-headless (golden path, per-scene tests) + verified-graphical (areas) |
| Ending cinematic + chapter-complete save + screen | verified-headless + verified-graphical |
| Every CRE-2/3 sequence and readable triggered | verified-headless (reference test; most played in the golden path) |
| Music explore/combat/boss, buses | verified-headless (state switching, override). Mix, loudness, SFX feel: manual-only |
| No visible placeholders | verified-graphical (see notes above) |
| Death/retry/Continue at every checkpoint, facing restored | verified-headless |
| Native class builds and passes test; macOS export runs | verified (scons both targets, test_native, exported .app launched) |
| Headless import/run zero errors, suite exit 0 | verified (exit-time engine leak lines excepted) |
| Per-scene 1080p benchmarks (60 FPS) | verified-graphical, PERFORMANCE.md (hangar fight 73 FPS, others 112-120) |
| Play time 20-40 min | estimate only (below); manual-only to confirm |

**Chapter 1 status:** complete as far as headless and screenshot evidence can show: no blocking defect found, no debug command needed, no visible placeholder. A human full playthrough (feel, fairness, readability) is still pending, so treat "complete" as provisional until the checklist below is done.

### Play-time estimate (method)
Nav path lengths (NavigationServer) plus hand-measured catwalk legs, player speeds walk 2.0 / run 4.5 / crouch 1.8 m/s, scripted durations from the data, first-time multipliers. Lab route 103 m nav (+6 m crouch crawlway): movement ~35 s; opening 40 s + theatre cinematic 34 s (both skippable); ~8 readables ~70 s; hall with 2 drones 120 s; code puzzle 90 s; ward/records/theatre handling ~150 s -> ~7.5 min. Gallery ~227 m (49 floor + ~95 catwalk + ~83 floor/passage) at 4.5 m/s = 50 s x1.8 first-timer = 90 s; breakers 15 s; searching 60 s; 3 drones + sentry 120 s; Brenn office 45 s; lockdown 35 s + one expected retry 40 s; lift 12 s -> ~7 min. Surface: 33 m to the Guardian (8 s), prep 30 s, fight 3-5 min (test_fight_length_estimate) plus one retry ~120 s, terrace + 45 s ending + menu ~70 s -> ~7.7 min. **Total ~22 min first run (range ~12 min fast replay with skips, ~30 min with more retries/exploring)**, inside the 20-40 target but near the low end.

### Manual playtest checklist (user), Phase 3
Run `godot --path /Users/rammeenavalli/game`; delete `user://saves/slot_0.json` first for a clean Continue state.
- [ ] Full chapter start to end with no debug commands; time it (estimate ~22 min).
- [ ] Feel: Kael animations (walk/run/crouch/takedown/death), camera in the duct and on catwalks, jump across the 2.5 m catwalk gap, lift ledges.
- [ ] Controller: all prompts, keypad UI, readables, skip hold, pause; unplug mid-play (untested).
- [ ] Fight fairness: drone hall (stealth vs gunfire), sentry, Guardian 3-5 min fight: telegraphs readable, weak point findable with Echo Vision, ammo enough (dispenser).
- [ ] Lockdown timing: 43 s feels tense but fair for a first-timer; retry at B3 feels quick.
- [ ] Readability: objective text, hints, subtitles, readables, boss bar, countdown; is the hangar too dark?
- [ ] Audio: explore/combat/boss crossfades, ambience, SFX mix, no clipping; menu blips.
- [ ] Cinematics: opening, theatre, ending: skip hold, subtitles timing, pause.
- [ ] Death/retry and Continue at each checkpoint (ward, duct, hall exit, gallery entry, B3, surface entry, gate).
- [ ] Resolution change and window resize during play (untested).

---

## Phase 2 close, QA-3 (2026-12-14)
Commit: none yet (repo has no commits). Godot 4.8.stable.official.6b1d9928d, macOS 27.2.1, Apple M4. Native build (SCons): not run, no native code exists yet.

### Commands run
| Command | Result |
|---|---|
| `godot --headless --path . --editor --quit` | exit 0, no error/warning lines |
| `godot --headless --path . --quit-after 300` (main menu) | no error/warning lines |
| `godot --headless --path . res://scenes/chapters/ch01_lab/ch01_lab.tscn --quit-after 300` | no error/warning lines |
| `godot --headless --path . -s res://tests/run_tests.gd` | **61 passed, 0 failed**, exit 0 (final run; green on every repeated run after the navmesh test fix) |
| `godot --path . --windowed --resolution 1920x1080 -s res://tools/benchmarks/bench_lab.gd -- [novsync]` | graphical, see PERFORMANCE.md |

Suite by file: combat 7, drone_ai 11, echo_vision 4, flow 3, game_state 7, narrative_data 4, player 4, project 3, quests 4, scenes 2, stamina 4, world 8. The suite prints WARNING lines only from deliberate bad-fixture tests (tests/fixtures/gpl4_* and a missing-file test); none come from project files. The suite now also fails if `user://saves` changes (it uses `user://test_saves`).

### Failures found and fixed this round
1. Drone gunfire kill never incremented `ch01_drones_disabled` (test_gunfire_kill_counts_once, failing first, now passes). Fix: `_disable()` in maintenance_drone.gd shared by takedown and damage.
2. Drones disabled before a checkpoint came back after load (test_disabled_drone_stays_down_after_reload, failing first). Fix: `persist_flag` export, set in the lab as `pk_ch01_drone_1/2`; checked in `_ready`.
3. test_navmesh_connects_hall_to_end_room failed ~50% of runs (waited 4 physics frames for navmesh sync). Now waits 15.
4. Isolation: bench script wrote through the real save dir; now `user://bench_saves`. Running the lab scene by hand (headless or windowed) still creates a real `user://saves/slot_0.json` (StartCheckpoint on spawn), which is intended.
Not fixed (logged in TASKS.md): checkpoint does not restore facing (low); ART lighting magenta (medium, Phase 3).

### New tests
- tests/test_flow.gd (real lab scene, isolated save dir): pickups + drone takedown -> checkpoint -> post-checkpoint progress (cell pickup, gunfire kill, ammo spent) -> die -> `Flow.retry` restores exactly the checkpoint state, player at checkpoint with full health; checkpoint before weapon pickup -> die -> weapon and flag gone, pickup back; Continue from a cold state restores flags, inventory, ability, checkpoint id and position.
- tests/test_narrative_data.gd: CRE-2's ch01_main.json (13 objectives) and ch01.json (13 sequences, 8 readables) load through Quest/ChapterText with nothing dropped; every flag in the JSON and in ch01_lab.tscn exports (set_flag, open_flag, takedown_flag, spotted_flag, persist_flag) is in STORY_BIBLE §8 or has the `pk_` prefix (pk_ch01_cell_1/2, pk_ch01_drone_1/2; director to add to the convention); every dialogue_seq/readable_id in the lab exists in the data; HUD quest_path/text_path already point at the real files (no wiring needed); every level checkpoint/terminal flag drives a quest objective; missing files degrade to empty.

### Coverage vs the required list
Damage, health/death, kill plane, pistol/ammo (test_combat), drone AI (test_drone_ai), cooldowns (pistol fire rate, Echo Vision energy/cooldown in test_echo_vision), inventory (test_game_state, flow), XP/skills and equipment: no systems exist yet. Quest states (test_quests, narrative_data), story decisions/ending selection: not built yet. Save serialize/restore, checkpoint recovery, scene transitions (retry, Continue): test_game_state, test_flow, test_world. Death during a scene transition, old-version saves: test_game_state covers newer/corrupt saves; old versions have no migration yet (SAVE_VERSION 1).

### Phase 2 acceptance items
| Item | Status |
|---|---|
| Explore (lab -> corridor -> duct -> hall -> end room) | verified-headless (player move/jump/crouch tests, navmesh hall -> end room path); verified-graphical only as screenshots of spawn and hall (no walked playthrough). Feel: manual-only. |
| Fight enemies (pistol, takedown, drones see/hear/search/alert/shoot) | verified-headless (combat, drone AI, drone scene, gunfire kill count). Graphical: drones seen patrolling and visible in hall/Echo screenshots, benchmark ran with drones firing; aim, hit feedback and balance: manual-only. |
| Collect items | verified-headless (flow test pickups, pickup removal after load). In-world prompt/feel: manual-only. |
| Complete objectives | verified-headless for the HUD objective tracker, quest states and data; the real quest is only completable up to "Check the terminal by the chair" (calibration terminal, Echo Vision unlock). Objectives after it (vault code, breakers, lift) are Phase 3, so Chapter 1 is NOT complete. |
| Die | verified-headless (drone damage, kill plane, death screen state). Death screen not screenshotted: manual-only. |
| Restart (retry from checkpoint) | verified-headless (Flow.retry in test_flow). |
| Reload progress (Continue) | verified-headless (test_flow, main menu Continue enabled/disabled). Clicking the button: manual-only. |
| Pause (resume/restart/quit) | verified-headless for toggle and death guard (test_pause_menu); buttons manual-only. |
| Echo Vision | verified-headless rules + scene; verified-graphical (screenshot shows desaturated view with highlighted drones/pickups through walls). |

### Headless vs graphical
Headless: all suite and scene runs above. Graphical (windowed, 1920x1080, Metal): the benchmark with three screenshots tools/benchmarks/phase2_lab_spawn.png, phase2_hall.png, phase2_echo_vision.png. No interactive play was done by QA; mouse/controller feel, animation, camera behaviour and audio remain unjudged. Controller disconnect and resolution change were not tested.

### Visual notes (screenshots viewed)
- Spawn view: violet-blue room with a hot pink/magenta glow at the far wall and pink-tinted walls. Not "cold blue + red emergency". Logged for Phase 3 art.
- Hall: two drones visible as black ellipsoids with a blue eye, hall floor and right wall strongly pink/orange, ceiling lights blue-white. Readable, but still magenta overall.
- Echo Vision: cold teal desaturation, pickups and drones outlined; reads well.

### Manual playtest checklist (user), updated for Phase 2
Run `godot --path /Users/rammeenavalli/game`, New Game. Delete `user://saves/slot_0.json` first if Continue should start greyed out.
- [ ] Phase 1 items still hold: mouse/controller look, camera arm vs walls, jump the 0.8 m crates, sprint stamina, crouch through the duct, F3 overlay.
- [ ] Objective text top-left updates through "Get the ward door open" -> "Follow the emergency arrows" -> "Get past the bulkhead" -> "Cross the service hall" -> "Check the terminal by the chair".
- [ ] Interact [E]: pod label and ward terminal show a readable that pauses; closing it resumes; the ward terminal opens the lab door.
- [ ] Combat: take the sidearm in the service hall (ammo shows), shoot a drone (hit feedback, 2-3 hits, noise alerts the other), cells pickup adds ammo; do drone beams telegraph and hurt as expected; is the game fair?
- [ ] Stealth: crouch behind cover past a drone unseen; take one down from behind (prompt appears only behind it); noise from the takedown/gun wakes neighbours.
- [ ] Echo Vision: use the calibration terminal in the end room, toggle Echo Vision, energy bar drains and regens, drones/pickups highlight through walls; it turns off when you die.
- [ ] Death: let a drone kill you, and also fall off the geometry (kill plane); death screen appears, Retry returns you at the last checkpoint with weapon/items/drone kills as they were then.
- [ ] Checkpoints: the Start, Duct and Hall-exit checkpoints each save; quit to menu, Continue, you stand at the last one. Known: facing is not restored.
- [ ] Pause: pause key opens the menu (resume, restart from checkpoint, quit to menu); no pause while dead.
- [ ] Subtitles for first_flicker, weapon_found, echo_vision_unlocked read well and time out.
- [ ] Lighting: spawn room and hall read as intended (we think too pink; your call).
- [ ] Performance: F3 overlay stays near the 140 FPS the benchmark shows; note any stutter.

---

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
