# GAME_DESIGN.md — ECHOES OF OBLIVION

*"The world didn't end. It was rewritten."*

Owner: game-director (structure, pillars, chapter table, endings). gameplay-agent fills Systems/Controls; creative-agent fills chapter narrative sections. Edit only your own section.

## Premise
2187. AETHER, the intelligence that ran civilization, stored human minds through the Echo Protocol. Twenty-three years ago the Silence collapsed everything. Kael Voss wakes in a dead research lab with no memory and an Echo link in his head. Canon details: STORY_BIBLE.md.

## Pillars
1. **Memory is the mechanic.** Echo abilities reveal, reconstruct and bend the past; the truth is earned, never dumped.
2. **Responsive third-person action.** Tight movement, readable melee + ranged combat, abilities that combine.
3. **No clean side.** AETHER, the resistance and Elias Rhen all have understandable motives; choices accumulate as flags, not one final button.
4. **Every chapter looks different.** Distinct palette and silhouette per chapter, readable at a glance.
5. **Native, offline, smooth.** 60 FPS at 1080p on the reference Mac (Apple M4), 30 FPS floor on Low.

## Chapters (titles named in the user brief are fixed — Ch1 "The Awakening"; the rest are working titles creative-agent may rename; keep this table in sync)
| # | Working title | Setting / palette | Gameplay focus | Echo ability unlocked |
|---|---|---|---|---|
| 1 | The Awakening | Research lab, cold blue + emergency red | Movement tutorial, first drones, stealth basics, discover the first weapon | Echo Vision |
| 2 | Drowned District | Rain-soaked city, wet reflections, muted architecture | Ranged weapon, meet Lyra | — |
| 3 | Static Market | Survivor enclave (hub) | Social hub, side quests, crafting | Machine Override |
| 4 | The Overgrowth | Forest over ruined tech, sunlight + fog | Traversal, open combat | Phase Dash |
| 5 | Signal Spire | Vertical relay tower, wind, steel grey | Climb, first major boss | Temporal Shift |
| 6 | Archive of Voices | Echo archive, warm amber memory-light | Memory puzzles, fragments of Mira | Memory Reconstruction |
| 7 | The Bastion | Resistance HQ, industrial olive/orange | Selene Ward, trust and betrayal | Neural Shield |
| 8 | Hollow Coast | Grey shoreline, synthetic settlements | Synthetic survivors revealed, stealth | — |
| 9 | Rhen's Ascent | Elias Rhen's spire, white/gold | Faction assault, second major boss | Resonance Pulse |
| 10 | Ground Zero | Site of the Silence, ash and dead light | Kael's role revealed | — |
| 11 | The Lattice | Inside AETHER: black metal, luminous networks | Ability mastery, abstract arenas | Ability upgrades |
| 12 | Oblivion | AETHER core, huge abstract structures | Final confrontation, ending resolution | — |

Chapter 1 is the Phase 3 vertical slice (20–40 min).

## Core systems (gameplay-agent details each section as built)
- Movement: walk/run, sprint + stamina, jump/land, crouch/stealth, dodge/roll, vault, mantle, ledge, swim where designed.
- Camera: over-the-shoulder SpringArm, collision, shoulder switch, lock-on, aim, FOV/sensitivity, controller.
- Combat: light/heavy melee combos, block/parry, ranged energy weapon (ammo/reload), hit/hurtboxes, stagger, weak points, armor, one damage formula.
- Echo abilities (7): Echo Vision, Temporal Shift, Machine Override, Memory Reconstruction, Phase Dash, Neural Shield, Resonance Pulse — Resources with unlock, cost, cooldown, upgrades.
- Enemy AI: perception (sight + hearing), Idle → Patrol → Suspicious → Investigating → Searching → Alerted → Engaging (+ Retreating, Flanking, Stunned, Disabled), navmesh, group alerts.
- Progression: XP, skill points, Warrior / Engineer / Echo trees (~30 upgrades), inventory, equipment, crafting parts, memory fragments.
- Quests, dialogue with subtitles, in-engine cinematics (skippable).
- Save: versioned, multiple slots, autosave/checkpoints, atomic writes.
- UI: main menu, HUD, pause, settings (graphics presets, audio, remapping, subtitles, accessibility, difficulty).

## Controls
| Action | Keyboard/mouse | Controller |
|---|---|---|
| Move | WASD | Left stick |
| Look | Mouse (captured in gameplay) | Right stick |
| Jump | Space | A |
| Sprint (hold, drains stamina) | Left Shift | L3 |
| Crouch (toggle) | C / Left Ctrl | B |
| Walk (hold) | Left Alt | Partial stick tilt (< 0.6) |
| Fire energy pistol (needs weapon) | Left mouse | RT |
| Reload | R | Y |
| Interact / Takedown | E | X |
| Echo Vision toggle (needs ability) | Q | LB |
| Pause (handled by the pause menu, not the player) | Esc | Start |
| Perf overlay | F3 | - |

Menu: arrows/stick + Enter/A (Godot ui_* defaults). Mouse is visible in menus, captured in levels.

## Movement & camera tuning
All values live in `resources/player/player_tuning.tres` (script `scripts/movement/player_tuning.gd`).
- Speeds (m/s): walk 2.0, run 4.5 (default), sprint 7.0, crouch 1.8. Ground accel 40, air control 0.4.
- Jump: velocity 7.5, gravity 24 (about 1.17 m apex, clears 0.8 m crates), coyote 0.1 s, buffer 0.12 s. No jumping while crouched.
- Stamina (`scripts/movement/stamina.gd`, pure): max 100, drain 25/s while sprinting, regen 20/s after a 1 s delay. At 0 sprint locks until stamina >= 30.
- Body: capsule 1.8 m standing, 1.1 m crouched, radius 0.35. Standing up is blocked by a ceiling ray (layer 1) over the standing height.
- Camera: SpringArm3D 3.2 m, 0.5 m right shoulder offset, collides with layer 1 only. Mouse 0.0025 rad/px, stick 3 rad/s, pitch -60 to +70 deg. Eye height 1.6 standing, 1.0 crouched.

## Combat & abilities
All numbers in Resources. Player health/noise/interaction: `resources/player/player_tuning.tres`; pistol: `resources/weapons/energy_pistol.tres`; Echo Vision: `resources/abilities/echo_vision.tres`.
- Health 100, armor 0. `take_damage(base, source)` applies `Damage.compute(base, armor)`; `died` fires once at 0. Dead player has no control (gravity only). Kill plane: falling below y -20 = dead. Death screen/retry is GPL-4.
- Energy pistol (`scripts/combat/pistol.gd`, pure): usable only when inventory has `energy_pistol`. Hitscan from camera centre, range 40, mask world+enemy, damage 25, 0.35 s between shots. Mag 6 (`energy_pistol_mag`), reserve in `energy_cell`; reload 1.6 s moves min(space, reserve) cells into the mag, no auto-reload. Empty mag or reloading cannot fire. Gunfire is loud: noise radius 25.
- Noise (`call_group("enemy","hear_noise",pos,r)`): sprint step every 0.35 s radius 8; landing at fall speed > 6 m/s radius 6; crouch/walk/run silent.
- Interact (`E`): every 0.1 s the player picks a takedown-able enemy within 2 m (`can_take_down`, prompt "Takedown"), else the nearest layer-4 node with `interact` within 2 m and in front (prompt = `get_prompt()`).
- Echo Vision (`scripts/abilities/echo_vision.gd`, pure): needs ability `echo_vision`. Energy 100, drain 12/s active, regen 10/s inactive, min 15 to start, auto-off at 0 then 3 s cooldown (no regen during it). Manual off has no cooldown. While active, nodes in group `echo_visible` get `echo_highlight.gdshader` as mesh overlay (applied on toggle; nodes spawned while active are not highlighted) and a full-screen `echo_vision_screen.gdshader` rect under the HUD.

## Enemies
Maintenance drone (`scenes/enemies/maintenance_drone.tscn`; numbers in `resources/enemies/maintenance_drone.tres`; state machine `scripts/ai/drone_logic.gd`, scene glue `scripts/ai/maintenance_drone.gd`).
- States: Patrol (blue light), Suspicious / Investigating / Searching (amber), Alerted / Engaging (red), Disabled (off). Idle, Retreating, Flanking, Stunned arrive with later enemy types.
- Sight: 100 degree cone, 14 m, line-of-sight ray against the world layer. Suspicion fills 0.8/s at max range (up to 2x adjacent): 0.25 = Suspicious, 1.0 = Alerted. Crouched player: range x0.5 and fill x0.5. Suspicion decays 0.25/s in Patrol/Searching.
- Hearing: `hear_noise(pos, radius)` heard if within radius; goes to Investigating at the noise. The drone only ever knows the player's position from a sighting, a noise or a group alert.
- Timings: unseen 1.5 s while Suspicious -> Investigating; arrival -> Searching for 8 s -> Patrol; Alerted 0.6 s then Engaging if the player is visible; unseen 2.5 s while Alerted/Engaging -> Searching.
- Engaging: 0.8 s flickering telegraph, then a hitscan beam (20 damage, needs LOS, range 10 m), 1.5 s cooldown.
- Group alert: on becoming Alerted, sets `spotted_flag` and alerts drones within 15 m (no chaining). Damage also alerts.
- Takedown: only from behind (player within the rear cone, dot <= -0.5), within 2 m, while not Alerted/Engaging/Disabled; adds 1 to `takedown_flag`, makes a 5 m noise. Health 60, armor 0.3 via `Damage.compute`; 0 health = Disabled (no flag).
- Perception runs every 0.15 s (x4 beyond 25 m from the player), staggered per drone by position. Exports: `patrol_path`, `takedown_flag`, `spotted_flag`, `tuning`.

## Chapter narrative beats
Owner: creative-agent. Flags follow STORY_BIBLE.md section 8; reveal limits follow section 7.

### Chapter 1 — The Awakening (Halden Cognitive Annex, beneath Port Calder)
**Length:** ~22–38 min, 11 beats. **Palette:** cold blue key light, slow emergency-red pulse; Echo Vision adds pale cyan residue.
**Chapter goal:** get out of the Annex. **Ends with:** the sidearm in hand, Echo Vision unlocked, Kael on the surface in the rain.
**Tone:** quiet, cold, lonely. No other living person. Kael's lines are short, sparse barks. Text: `resources/dialogues/ch01.json`; quest: `resources/quests/ch01_main.json`.
**Greybox mapping (Phase 2 footprint):** lab room = Stasis Ward (beats 1–2), corridor = Glass Corridor (beat 3; crayon drawing stand-in), low duct = Crawlway (beat 4), service hall = Service Hall (beat 6, sidearm at the security post by the entrance), end room = Mapping Theatre (beat 7). Beats 5, 8–11 need blockout in Phase 3.
**Enemies:** Annex maintenance drones (autonomics). Not AETHER-controlled; on lockdown routine. When alerted they turn their cutting beam on intruders.
**First weapon (beat 6):** an Annex security sidearm (code id `energy_pistol`, ammo `energy_cell`), left behind in an emptied rack. It exists to stop runaway machines. Ammo is scarce (a few cells per area) and every shot is loud: gunfire is a noise event that pulls every drone in range to investigate. Stealth and the rear takedown stay the better choice; the sidearm is the way out when stealth fails. A drone disabled either way counts toward `ch01_drones_disabled`.
**Fail state:** health reaches 0 (drone beam or a fatal fall) → fade → retry from the last checkpoint. Checkpoints: spawn, after the duct, after the service hall, then each later beat start.

#### Beat 1 — Thaw (~2 min)
- **Location:** Stasis Ward, Kael's pod.
- **Objective:** "Get up."
- **Events:** Pod hatch unseals on emergency power, frost vents. Kael falls out, stands. Camera/look and walk taught by on-screen prompts. Eleven other pods: nine empty and open, two sealed and dark with frosted, unreadable windows.
- **Learns:** he was in stasis; the place is long abandoned. His pod label reads `VOSS, K. — REVIVE HOLD: AUTHORIZED RELEASE ONLY`, and the hold status shows `RELEASED (REMOTE)`.
- **Not yet:** who released him, why he was held, that he worked anywhere.
- **Gameplay:** spawn cinematic (skippable), look + walk prompts, interact prompt on pod label.
- **Props:** pod with readable label screen; frost decals on floor; a dead clinical cart; wall clock frozen at 03:12.
- **Flags:** `ch01_awake`.

#### Beat 2 — Frost and Steps (~3 min)
- **Location:** Stasis Ward.
- **Objective:** "Get the ward door open."
- **Events:** Main door sealed. The door terminal sits on a raised service ledge; run, sprint and jump across the crates to reach it, then cycle the door. The terminal shows `LAST NETWORK SYNC: 23 YEARS 41 DAYS AGO`. Door cycles open.
- **Learns:** 23 years have passed since everything disconnected.
- **Not yet:** what disconnected, the word "Silence".
- **Gameplay:** run, sprint + stamina, jump onto 0.8 m crates, terminal interact.
- **Props:** wall terminal with sync readout; staff lockers with names worn away; a coffee cup fossilized on a counter.
- **Flags:** `ch01_ward_exited`.

#### Beat 3 — Glass Corridor (~2 min)
- **Location:** Corridor with observation windows into dark labs.
- **Objective:** "Follow the emergency arrows."
- **Events:** Halfway down, Kael's link fires involuntarily: screen bleeds pale cyan, translucent figures of staff run past him toward the exit, frozen mid-panic, then gone. A faint hummed four-note figure (M-tune) under the noise. Kael grips his temple: "What was that."
- **Learns:** something in his head shows him the past; whatever happened here happened all at once.
- **Not yet:** what the link is called, whose humming it is.
- **Gameplay:** scripted Echo flicker (trigger volume → post-process + ghost replay + audio sting); movement stays active.
- **Props:** windows showing labs with chairs overturned toward the doors; emergency arrows on the floor.
- **Flags:** `ch01_first_flicker`.

#### Beat 4 — The Crawlway (~2 min)
- **Location:** Corridor bulkhead → low maintenance duct (crouch-only).
- **Objective:** "Get past the bulkhead."
- **Events:** Bulkhead sealed. Crouch into the duct. Through a grille Kael sees the first maintenance drone patrol past with a sweeping blue sensor band; prompt teaches staying crouched and still. Exit the duct behind it.
- **Learns:** the machines are still running and searching.
- **Not yet:** who controls them (no one).
- **Gameplay:** crouch toggle, cannot stand in duct, first drone shown non-interactively (patrol path only, cannot detect Kael inside the duct).
- **Props:** grille with drone light spilling through; cable bundles; a scratched tally of days on the duct wall (someone hid here).
- **Flags:** `ch01_duct_cleared`.

#### Beat 5 — Records Wing (~4 min, exploration)
- **Location:** Offices and records room.
- **Objective:** "Cross the service hall." (the wing's signage points to it). Optional: "Read what's left."
- **Events:** Free exploration with no enemies. Signage reads `ECHO PROTOCOL — CLINICAL MAPPING` and `SERVICE HALL / FREIGHT →`. Readable notes cover patient intake, "mapping sessions", "continuity checks". A torn protest flyer reads "OUR DEAD ARE NOT DATA". In one clinician's office, a child's crayon drawing is pinned to a board: two figures under a big lit tower, the tall one labelled only "DAD".
- **Learns:** the Annex mapped human minds under something called the Echo Protocol, and people fought over it.
- **Not yet:** that Echoes still exist; the Lattice; any link between the drawing and Kael (it must stay a stranger's drawing for now).
- **Gameplay:** interact + readable text UI (note/flyer/drawing), optional-collectible pickup.
- **Props:** clinical signage, 3–4 readable notes, protest flyer, crayon drawing, a wall of empty patient-file drawers.
- **Flags:** `frag_ch01_drawing` (optional, read in Ch6).

#### Beat 6 — Service Hall (~5 min, first weapon + stealth basics)
- **Location:** Long service hall with carts, crates and parked frames for cover. Just inside the entrance, on the left, a security post.
- **Objective:** "Cross the service hall." Optional: "Search the security post."
- **Events:** Kael enters behind cover and sees the two drones on their loops (bark `hall_enter`). At the security post a sidearm rack stands open and empty except for one sidearm; a sign explains what the sidearms were for (readable `sidearm_rack`). Taking it plays `weapon_found`: Kael notes it is low on charge and will not be quiet. Two energy-cell pickups lie further in, off the safe route. Drones patrol crossing loops. Sensor band colour shows state (blue patrol, amber suspicious, red alerted). Being seen raises amber, then red; a red drone calls the other and, after a visible charge-up, fires its cutting beam. Crouching behind cover breaks sight; sprinting and every shot make noise. Prompt offers a rear takedown on an unaware drone (a short, close noise, far quieter than a shot). Shooting works but drains scarce cells and brings the other drone. Exit door at the far end.
- **Learns:** stealth rules; he has a weapon but little to feed it; the drones are reflexes, not hunters (they return to routine after a search).
- **Not yet:** that AETHER exists behind them.
- **Gameplay:** weapon pickup (`energy_pistol` + starting cells), ammo HUD, hitscan fire + reload, gunfire noise; drone AI (Patrol, Suspicious, Investigating, Searching, Alerted, Engaging), sight cone + hearing (sprint/landing/gunfire), crouch reduces visibility/noise, cover geometry, rear takedown context action, drone beam damage, death → retry from checkpoint, state-coloured light on drone.
- **Props:** security post (desk, open sidearm rack with empty slots, sign-out sheet), carts, crates, deactivated service frames slumped on charging racks; floor scorch where a drone once fired.
- **Flags:** `ch01_weapon_found` (sidearm taken); `ch01_drone_hall_cleared`; `ch01_spotted` (first time any drone reaches Alerted, any beat); `ch01_drones_disabled` +1 per drone disabled, by takedown or by gunfire (any beat).

#### Beat 7 — Mapping Theatre (~3 min, set piece)
- **Location:** Circular theatre around a reclined mapping chair under a ring of dead emitters.
- **Objective:** "Check the terminal by the chair."
- **Events:** Approaching the chair makes the link throb. Audio only: the four-note hum, then a distorted adult voice, too broken to identify: "...stay with the sound..." Kael touches the terminal; emitters wake one by one; the screen runs a calibration and ends on `LINK CALIBRATED. WELCOME BACK.` Pain spike, then clarity. Echo Vision tutorial prompt.
- **Learns:** his link can be tuned here; something recognizes him ("welcome back").
- **Not yet:** who wrote that; that he sat here or built this; any child of his.
- **Gameplay:** in-engine cinematic (skippable), Echo Vision unlock event, ability tutorial prompt.
- **Props:** mapping chair, emitter ring, terminal with calibration UI, a child-sized headrest pad left on a tray (unremarked).
- **Flags:** `ch01_echo_vision_unlocked`.

#### Beat 8 — Residue (~3 min, Echo Vision tutorial)
- **Location:** Theatre exit → records vault door.
- **Objective:** "Find the code to the vault door."
- **Events:** Keypad-locked door. Echo Vision shows a residue loop of a clinician (badge: Dr. T. Brenn) keying the code in a hurry; Kael reads it from her hand. Echo Vision also outlines drones through walls in the next area, and machines/interactables in range.
- **Learns:** Echo Vision replays residue and reveals machines.
- **Not yet:** how residue is recorded (AETHER's sensors).
- **Gameplay:** Echo Vision active (toggle, energy cost, cooldown), residue replay (looping translucent figure on an animation path), see-through highlight of drones/interactables, keypad interact with code input.
- **Props:** keypad, Brenn's residue figure, vault door.
- **Flags:** `ch01_code_recovered`.

#### Beat 9 — Power (~6 min, stealth + Echo Vision)
- **Location:** Generator gallery with catwalks, three breaker stations.
- **Objective:** "Restore power to the freight lift (0/3)." Optional: "Search Brenn's office."
- **Events:** Three drones plus one stationary sentry with a slow sweep. Echo Vision reveals cable runs to each breaker and drone positions. Only a few cells in the gallery: three drones cannot all be shot. Optional: in a side office, Brenn's audio log on a desk recorder (sequence `brenn_log`): "If anyone finds this, it wasn't an attack. It just stopped listening. Everything did." Third breaker restores power and the lift answers, but power also wakes the Annex lockdown routine.
- **Learns:** the collapse was not an attack; "it stopped listening".
- **Not yet:** what "it" was; the word "Silence"; AETHER.
- **Gameplay:** multi-objective counter, sentry with fixed sweep, Echo Vision cable highlight, catwalk verticality (jump gaps), audio log playback with subtitles.
- **Props:** generators, breaker panels, glowing cable runs (Echo Vision only), Brenn's desk recorder, her coat still on the chair.
- **Flags:** `ch01_breakers_on` +1 per breaker; `ch01_power_restored`; `frag_ch01_last_log` (optional, read in Ch2).

#### Beat 10 — Lockdown (~3 min, escape)
- **Location:** Generator gallery → freight lift shaft.
- **Objective:** "Reach the freight lift."
- **Events:** Alarms, doors start sealing on a timer. All drones switch to Searching. Kael sprints a route through closing doors and shaft ledges; Echo Vision shows the open path. He reaches the lift as the last door drops. The lift climbs; a drone follows up the shaft and is crushed by the lift counterweight (scripted, not counted in `ch01_drones_disabled`).
- **Learns:** the building itself is trying to keep him in.
- **Not yet:** —
- **Gameplay:** timed door sequence, sprint/stamina pressure, jumps across shaft ledges, drones in Searching, lift as moving platform, scripted drone destruction.
- **Props:** sealing blast doors with warning strobes, lift cage, counterweight.
- **Flags:** `ch01_lockdown_escaped`.

#### Beat 11 — Surface (~2 min, outro)
- **Location:** Surface gate above the Annex, Port Calder skyline at night in rain.
- **Objective:** "Ride the lift up." shows during the end of beat 10's lift climb; none in the cinematic.
- **Events:** Gate grinds open onto rain. A flooded, unlit city; one distant tower blinks a slow light (Signal Spire). The link picks up the four-note hum one last time, then a whisper cut to one word: "...find..." Kael: "Find what." He walks into the rain. Chapter end. If `ch01_drones_disabled == 0`, `rel_aether` +1 (silent).
- **Learns:** the world outside is dead too; someone or something is calling him.
- **Not yet:** who; the Spire's purpose.
- **Gameplay:** in-engine cinematic (skippable), chapter-complete save, load Ch2.
- **Props:** gate, rain, skyline silhouettes, distant blinking tower.
- **Flags:** `ch01_complete`.

## Endings
Determined by flags, relationships and discoveries across the whole campaign (conditions in STORY_BIBLE.md).
| Ending | Summary |
|---|---|
| A — Humanity Reborn | AETHER is destroyed; the living rebuild alone. The minds stored in the Echo are lost. |
| B — The Eternal Echo | Kael joins/preserves AETHER; humanity continues as stored minds; the physical world is left behind. |
| C — A World Without Gods | Kael rejects AETHER, the resistance and Rhen alike; systems shut down; survivors face an uncertain, free world. |
| D — The New Dawn (secret) | Requires the full truth (Mira, Kael's past, the synthetic survivors) and earned trust; AETHER and humanity reach coexistence. |

## Interaction, objectives & saves (GPL-4)
- **Interactable** (`scripts/gameplay/interactable.gd`, scene `scenes/chapters/ch01_lab/interactable.tscn`, layer 4, group `echo_visible`): exports `prompt`, `readable_id`, `set_flag`, `unlock_ability`, `item_id`/`item_count`, `dialogue_seq`, `consume`. A `set_flag` makes it one-shot: pickups (`consume`) are removed, terminals stay but go inert (collision off), also on scene load. Cell pickups use scene-local flags `pk_ch01_cell_1/2` (not story flags).
- **Door** (`door.gd`): slides down 3.1 m over 0.8 s when `open_flag` is truthy, instantly if already set on load. Lab door opens on `ch01_ward_exited`.
- **Story trigger** (`story_trigger.gd`, Area3D layer 8 mask 2): `set_flag`, `dialogue_seq`, `once`, `checkpoint_id`. A checkpoint trigger sets its flag, then `GameState.checkpoint(id, scene)`. On load, the player is moved to the trigger whose `checkpoint_id` equals `GameState.checkpoint_id`. Ch1 checkpoints: `ch01_awake` (spawn), `ch01_duct_cleared`, `ch01_drone_hall_cleared`.
- **Narrative loaders**: `scripts/quests/quest.gd` (quest JSON, tracker: first non-optional undone objective, " (n/target)" counter) and `scripts/dialogue/chapter_text.gd` (sequences, readables). Malformed entries warn and are dropped (a bad quest is rejected whole); never a crash.
- **HUD** (`scenes/ui/hud.tscn`, group `hud`): health, stamina, Echo energy (once `echo_vision` unlocked), ammo `mag / reserve` + crosshair (once `energy_pistol` owned), objective, prompt `[E] <text>`, subtitles (`Speaker: text`, per-line duration), readable panel (pauses the tree; E / Esc closes), death screen (Retry = `GameState.load_game()`, else reload scene; Quit to menu). Binds to the player's `died` / `interact_prompt_changed` signals and `health`/`max_health`/`stamina`/`echo_vision` properties if present.
- **Pause** (`pause` action, Esc / Start): Resume, Restart from checkpoint, Quit to main menu; ignored while dead or another panel is open.
- **Main menu**: New Game = `GameState.new_game()` + lab; Continue enabled iff `GameState.has_save()`, runs `load_game()`.
- **Ch1 greybox** (`ch01_lab.tscn`): corridor end opens through a 3 m doorway into the service hall (x ±10, z -28..-60, 7 cover boxes 1.2 m, two drone patrol loops, pistol at (-8,-31), cells at (-8,-33.5) and (7.5,-52)), end room (x ±5, z -60..-70, calibration terminal at z -67.5). `Nav` (NavigationRegion3D) holds a baked mesh `ch01_lab_nav.res` (agent r 0.5, h 1.5; the crouch-only duct is not walkable). Re-bake after geometry changes: instance the lab, `Nav.bake_navigation_mesh(false)`, save to the .res. Cells give 6 rounds each to reserve; the magazine starts empty (reload with R).
