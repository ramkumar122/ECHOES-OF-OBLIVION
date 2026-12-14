# AGENTS.md — ECHOES OF OBLIVION

Development rules, agent ownership and architectural decisions. Owner: game-director.
Agent definitions live in `.claude/agents/`; workflow summary in `CLAUDE.md`.

## Rules
1. Godot 4.8 stable, GDScript for gameplay. C++ GDExtension (godot-cpp + SCons, `native/`) only where profiling proves GDScript is the bottleneck; the Phase 3 native class is a pipeline proof, not a requirement for gameplay code.
2. Ponytail: smallest complete change; Godot built-ins before custom code; no "for later" code.
3. Keep the project launchable after every change. Before reporting, run at least
   `godot --headless --path /Users/rammeenavalli/game --editor --quit` and the suite (`godot --headless --path /Users/rammeenavalli/game -s res://tests/run_tests.gd`), and fix every error your files cause. Native changes: `scons` in `native/` first.
4. Only edit files you own this round (see map + TASKS.md). Need a change in someone else's file? Describe it in your report; the director assigns it.
5. Shared docs: append exactly one dated line per finished task to the `## Log` section of PROGRESS.md; tick only your own task in TASKS.md; edit only your own section of GAME_DESIGN.md.
6. Tuning numbers live in Resources (`.tres`), not scattered in code.
7. New non-trivial logic (rule, formula, state transition) ships with a headless test in `tests/`.
8. Original IP only. Third-party assets only from verified permissive sources, recorded in ASSET_MANIFEST.md / LICENSES.md.
9. Never fake builds, tests, screenshots or numbers. A milestone is done only after qa-agent has built, run and tested it.
10. No browser build, no 2D game, no cloud/paid services, no runtime LLM. Offline native desktop only.
11. Ask the user before installing any tool.
12. Every QA close also exports the macOS release build (`tools/build/export.sh macos`) and launches the exported .app briefly to confirm it runs. No code signing/notarization before Phase 8 (needs the user's Apple Developer account).
13. Shared docs other agents also edit (PROGRESS.md log, TASKS.md, ASSET_MANIFEST.md, LICENSES.md, ARCHITECTURE.md, README.md): small targeted Edit calls on your own line/section only, never a whole-file rewrite.

## Ownership map
| Agent | Owns |
|---|---|
| game-director | AGENTS.md, TASKS.md, PROGRESS.md (structure + phase status), GAME_DESIGN.md (structure, pillars, chapter table, endings) |
| engine-agent | project.godot, export_presets.cfg, .gitignore, .gitmodules, default_bus_layout.tres (this phase), scripts/core/ (incl. `GameState`, `Music`), tools/build/, native/, ARCHITECTURE.md, README.md |
| gameplay-agent | scripts/{gameplay,combat,movement,abilities,ai,quests,dialogue,inventory,progression,save,audio,ui,chapters}/, scenes/{player,enemies,bosses,ui,cinematics}/, resources/{weapons,enemies,abilities,player}/, chapter level scenes `scenes/chapters/chNN_*/chNN_*.tscn` + their nav `.res`, GAME_DESIGN.md systems/controls sections |
| creative-agent | STORY_BIBLE.md, resources/{dialogues,quests,chapters}/, docs/cinematics/, GAME_DESIGN.md chapter narrative sections |
| art-audio-agent | assets/, tools/asset_generation/ (Blender pipeline + audio synthesis), chapter environment scenes `scenes/chapters/chNN_*/chNN_*_env.tscn`, ASSET_MANIFEST.md, LICENSES.md |
| qa-agent | tests/run_tests.gd, tests/lib/, tools/benchmarks/, TEST_REPORT.md, PERFORMANCE.md |

Other agents may add new test files `tests/test_<area>.gd` (and fixtures under `tests/fixtures/<area>_*`) for logic they own; qa-agent owns the runner and may fix any test.
TASKS.md may assign a file outside this map for one round; the task's "Files owned" list wins for that round. Two instances of the same agent may run in parallel only on disjoint files.

## Contracts
- **Main scene:** `res://scenes/ui/main_menu.tscn`. Scene changes via `get_tree().change_scene_to_file()`; no loader autoload until streaming is needed.
- **Chapter scene split:** `chNN_<name>.tscn` (gameplay: geometry, collision, spawn, encounters) instances `chNN_<name>_env.tscn` (art-audio: WorldEnvironment, lights, fog, light animation). Neither edits the other's file.
- **Physics layers (3D):** 1 world, 2 player, 3 enemy, 4 interactable, 5 projectile, 6 hitbox, 7 hurtbox, 8 trigger. Camera SpringArm collides with layer 1 only.
- **Input actions:** snake_case, defined in project.godot by engine-agent (list in TASKS.md ENG-1). Mouse look is read from `InputEventMouseMotion` in code; stick look from `look_*` actions.
- **Tests:** `godot --headless --path /Users/rammeenavalli/game -s res://tests/run_tests.gd` runs every `tests/test_*.gd`; exit code 0 = all pass. Test files extend `"res://tests/lib/test_case.gd"` by path (not class_name, so a fresh clone without `.godot/` works).

## Decisions
| Date | Decision | Reason |
|---|---|---|
| 2026-12-14 | Godot 4.8.stable.official, project at repo root | Installed version; one project, simplest paths. |
| 2026-12-14 | Forward+ renderer (Metal on macOS); `rendering_method.mobile="mobile"`; Compatibility (OpenGL3) fallback enabled for devices without RenderingDevice support | Target desktop quality; fallback keeps it launchable on weak GPUs. |
| 2026-12-14 | GDScript only; `native/` (godot-cpp, SCons) deferred | SCons not installed; user chose not to install now. Revisit when a measured bottleneck exists and SCons is available. |
| 2026-12-14 | No Blender pipeline; greybox with CSG/primitives; `tools/asset_generation/` deferred | Blender not installed; user chose not to install now. |
| 2026-12-14 | Headless test runner in plain GDScript (SceneTree script), no addons | Zero dependencies; runs in CI-less local setup. |
| 2026-12-14 | Dev performance overlay as an autoload in scripts/core/, toggled by F3 | Needed in every scene; Godot `Performance` monitors already give the data. |
| 2026-12-14 | Ownership additions: scripts/ui/ and resources/player/ → gameplay-agent; tests/test_<area>.gd may be added by the owning agent | Not covered by agent files; avoids overlap. |
| 2026-12-14 | Chapter titles follow the user brief (Ch1 = "Chapter 1 — The Awakening"). creative-agent may rename only working titles the brief does not name. CRE-1's rename to "Cold Start" reverted. | The brief names it; agents do not override the user. |
| 2026-12-14 | Where a creative outline conflicts with the brief, the brief wins. Ch1 includes "Discover the first weapon" (overrides CRE-1 "no weapon this chapter"). | Brief is the source of truth. |
| 2026-12-14 | OPEN CONTRACT (owner: engine + gameplay, Phase 2 wave 1, task ENG-2): the flag, save, quest, dialogue/subtitle and readable data formats must be defined in ARCHITECTURE.md before creative-agent writes any data file. creative-agent writes `resources/{quests,dialogues}/` only after ENG-2 is done. | Data written before the format exists would be rewritten. |
| 2026-12-14 | Narrative data (quests, dialogue, readables) is JSON under `resources/{quests,dialogues}/`; tuning stays in `.tres`. | Text-heavy, hand-authored by creative, diffable, validated by a test; tuning keeps typed Resources (rule 6). |
| 2026-12-14 | `GameState` autoload (scripts/core/game_state.gd, engine-agent) holds flags, inventory, abilities, checkpoint and versioned atomic JSON saves. Phase 2 uses one autosave slot (0); the API takes a slot number, manual-slot UI comes later. | One shared state store every system reads; engine owns it so two gameplay tasks can build on it in parallel. |
| 2026-12-14 | Phase 2 combat = one ranged energy weapon (hitscan, magazine + reserve ammo, reload) + rear takedown, one damage formula in scripts/combat/damage.gd (written by engine in ENG-2 as part of the contract, gameplay owns it after). Light/heavy melee, block/parry, dodge/roll, lock-on, aim zoom are deferred to the round before Chapter 2. | Smallest set that satisfies "fight enemies" and the Ch1 brief (first weapon) and CRE-1 (takedown). |
| 2026-12-14 | Ch1 drone states: Patrol, Suspicious, Investigating, Searching, Alerted, Engaging, Disabled. Idle/Retreating/Flanking/Stunned arrive with the enemy types that need them. | Ch1 has one enemy type; unused states are dead code. |
| 2026-12-14 | Phase 2 closed (QA-3, 61/61; main session re-run 61/61, commit f16a4ef). | All seven acceptance items verified-headless; feel/controller manual-only, pending the user. |
| 2026-12-14 | `pk_chNN_<id>` prefix added to STORY_BIBLE §8: scene-local persistence (pickups, disabled enemies, cinematics seen), gameplay-only, never read by narrative. | GPL-4/QA-3 needed per-node persistence; keeps story flags clean. |
| 2026-12-14 | Ch2 never depends on `ch01_weapon_found` for the weapon itself: Ch1 guarantees the sidearm before the Guardian (spare in the hangar locker, shown only if `energy_pistol` is missing), so Ch2 assumes it; Ch2 start still grants `energy_pistol` if absent (old/odd saves). `ch01_weapon_found` drives dialogue variants only. Chapter table Ch2 "Ranged weapon" = ranged combat depth (aim, more ammo types), not the first weapon. | The boss needs a weapon (no soft-lock); one rule instead of two branches. |
| 2026-12-14 | Ch1 is three scenes: `ch01_lab` (beats 1–8), `ch01_gallery` (9–10), `ch01_surface` (Guardian + 11). An exit trigger calls `GameState.checkpoint(<entry id>, <next scene>)` then changes scene, so every scene always has a matching save. | Disjoint files for parallel builders, smaller navmeshes; retry/Continue always land in the right scene. |
| 2026-12-14 | Guardian mini-boss (brief: "damaged Guardian security unit") is the first half of beat 11 in the gate hangar; pistol + Echo Vision weak point; a cell dispenser (interactable without flag) prevents ammo soft-lock. Melee/dodge stay deferred to the round before Ch2. | Brief requires the boss; Ch1 combat kit is pistol + takedown. |
| 2026-12-14 | Blender (5.3.1) and SCons (4.11.1) installed with user approval; export templates 4.8.stable installed. Blender pipeline (`tools/asset_generation/blender/`, `blender -b -P`, deterministic, GLB with UVs + `-col` collision) is the main way to replace placeholders; CC0 only for PBR textures (ambientCG/Poly Haven) and, if procedural is impractical, Kael's rigged/animated humanoid. | User resolved the blockers; brief names this pipeline. |
| 2026-12-14 | LODs: Godot's import-time mesh LOD generation (default on for GLB) is the LOD path; Blender scripts keep it enabled and do not hand-author LOD meshes unless a profile shows need. | Godot 4 has no LOD-by-name import; hand LODs would need manual HLOD wiring with no measured benefit. |
| 2026-12-14 | Level geometry: Blender architecture GLBs (one per Ch1 scene, built from the footprints frozen in TASKS.md) replace CSG shells; their `-col` collision is the world (layer 1) and the navmesh source. Gameplay keeps CSG only for pieces it still tunes (cover) until props arrive. | One geometry source; no double/z-fighting geometry. Verified: hidden CSG still collides, but that path was not needed. |
| 2026-12-14 | Native: one thin GDExtension class built for macOS universal (debug + release) as a pipeline proof; not used by gameplay yet. Windows/Linux exports exclude the native lib until cross-builds exist. Build outputs are not committed (build with `scons` after clone). | 140+ FPS, no bottleneck; keeps exports for other platforms loadable. |
| 2026-12-14 | Audio: `Music` autoload (engine) crossfades explore/combat per `MusicZone`; buses Master/Music/Dialogue/Ambience/SFX. Original audio synthesized by Python stdlib → WAV (SFX) and ffmpeg (installed) → OGG (music/ambience). No voice-over this phase (subtitles only). | No paid tools; ffmpeg already present; VO has no offline source with clear rights. |
| 2026-12-14 | Settings menu (volume, sensitivity, subtitles, presets) deferred to the round before Ch2 together with melee/dodge. | Not in the Phase 3 acceptance list. |
