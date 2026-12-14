# Cinematic — ch01_surface (Beat 11, Gate Hangar + Terrace)

Owner: creative-agent. Built by GPL-9 (cues, camera/AnimationPlayer), GPL-9b (Guardian presentation) and ART-8 (rain, city, Spire). Coordinates are `ch01_surface` footprint metres: hangar x −16..16, z −2..−36; gate opening x −3..3 at z −36; terrace x −12..12, z −36..−56, parapet at z −56; city at y −30 from z −80; Signal Spire at (150, −30, −900), ~250 m tall (light at about y 220).

## Part A — Gate hangar cue sheet (in gameplay, no camera takeover)
| Cue | Event |
|---|---|
| Arrival | Lift stops in the alcove (SFX `lift_stop`); spawn (0, 0, 0) facing −Z; checkpoint `ch01_lockdown_escaped`. Guardian at (0, 0, −28) facing +Z, clip `dormant`. Objective "Get to the surface gate." |
| Cross z −8 (trigger x −16..16) | `guardian.activate()` (2.5 s `activate`), `Music.override(ch01_boss)`, sequence `guardian_intro` (10 s). HUD hint at +6 s, 5 s: "Echo Vision [Q] shows weak points." |
| Health ≤ 50 % (Phase 2 entry) | Sequence `guardian_phase2` (7.2 s). |
| `defeated` | Sequence `guardian_down` (7.7 s); `Music.clear_override()`; `ch01_guardian_defeated` set by the Guardian → surface gate opens at once (rises 6 m over ~4 s, SFX `vault_door_open` pitched down until a gate sound exists). Objective "Step outside." |
| Cross z −33 | Checkpoint `ch01_guardian_defeated` (facing −Z). On load with the flag: Guardian collapsed, gate open, no boss music. |
| Death during the fight | Retry at `ch01_lockdown_escaped`, Guardian reset to full health and Dormant. |

## Part B — Ending cinematic
| Field | Value |
|---|---|
| Scene / node | `ch01_surface`, `EndingCinematic` (`scripts/gameplay/cinematic.gd`) |
| Plays | Ending trigger across z −50 (x −12..12) |
| `sequence_id` | `surface` |
| `done_flag` | `pk_ch01_cine_surface` |
| Length | 45 s |
| Audio | Ambience stays (`rain_city`, `wind_high`); `Music.override(ch01_ending)` at 0; `Music.stinger(m_tune)` at 14.0. |

At t 0 the player is placed at (0, 0, −54.6) facing −Z (shot 1 looks at the sky, so the move is unseen).

### Shots
| # | Time (s) | Camera position | Target | FOV | Content |
|---|---|---|---|---|---|
| 1 | 0.0–5.0 | (−2.0, 1.2, −48.0) | (0, 9.0, −62.0) | 60 | Rain falling through the terrace floodlight, black sky. |
| 2 | 5.0–9.0 | (0.9, 1.9, −52.6) | (0, 0, −160) | 50 | Over Kael's shoulder at the parapet: flooded streets, dark towers. |
| 3 | 9.0–14.0 | (3, 3, −58) → (10, 9, −78) | (0, −30, −260) → (−20, −10, −400) | 50 | Crane out over the drop: water between the towers, no lights anywhere. |
| 4 | 14.0–23.0 | (1.5, 2.2, −55.5) | (150, 200, −900) | 12 → 9 | Long lens on the Signal Spire, its slow light blinking. The hum and the whisper. |
| 5 | 23.0–31.0 | (0.25, 1.75, −57.2) | (0, 1.65, −54.6) | 35 | Beyond the parapet, facing Kael: rain on his face. "Find what." His eyes lift toward the light. |
| 6 | 31.0–45.0 | (0, 9, −38) → (0, 14, −34) | (0, 1, −56) → (40, 20, −400) | 50 | High wide from the gate: Kael small at the parapet, the city and the Spire beyond. Fade to black 42.0–45.0. |

### Lines (`surface`, starts at 0.0)
| Time (s) | Speaker | Text |
|---|---|---|
| 0.0 | — | [Rain on concrete. Wind across open water.] |
| 5.0 | Kael | A whole city. |
| 9.0 | Kael | Not one light. |
| 14.0 | — | [Humming, very faint.] |
| 19.0 | Voice | ...find... |
| 23.0 | Kael | Find what. |
| 27.0 | Kael | Start with that light, then. |

### Events
| Time (s) | Event |
|---|---|
| 0.0 | Place player at (0, 0, −54.6) facing −Z; `Music.override(ch01_ending)`. |
| 14.0 | `Music.stinger(m_tune)`; a faint cyan Echo Vision screen trace (0 → 0.2 → 0 over 9 s). |
| 42.0 | Fade to black (3 s). |

(The Spire light blinks on its own loop in the env scene; the gate is already open from Part A.)

### Skip / end state
Screen black; `pk_ch01_cine_surface` set. On `finished` (end or skip) GPL-9 runs the chapter end once: if `ch01_drones_disabled == 0` and `ch01_complete` was not yet set, `rel_aether` +1; set `ch01_complete`; `GameState.checkpoint("ch01_complete", "res://scenes/ui/chapter_complete.tscn")`; change to the chapter-complete screen.

## Needs
- GPL-6/GPL-9: a way to detect Phase 2 entry for `guardian_phase2` (a `phase_changed` signal on the Guardian, or GPL-9 polls `health <= max_health * 0.5` once).
- GPL-9: cues and cinematic above; checkpoint trigger at z −33; HUD hint text.
- GPL-9b / ART-6: `guardian_model` clips (`dormant`, `activate`, `stagger`, `death`), cracked back plating over a glowing core at `WeakPoint`, scorch decals and spent cells on the hangar floor, `surface_gate` open animation.
- ART-4 (optional): a heavy `gate_open` SFX; until then reuse `vault_door_open`.
- ART-8: rain, city, Spire light visible on the long lens (shot 4: FOV 9–12 from the terrace).
