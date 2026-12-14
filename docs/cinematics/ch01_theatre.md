# Cinematic — ch01_theatre (Beat 7, Mapping Theatre)

Owner: creative-agent. Built by GPL-7 (camera/AnimationPlayer) and GPL-7b (chair, emitter ring, tray). Coordinates are `ch01_lab` footprint metres (theatre x −5..5, z −60..−70, ceiling 4; hall doorway at z −60, vault antechamber doorway at z −70). Positions marked *suggested* are not in the frozen footprints.

| Field | Value |
|---|---|
| Scene / node | `ch01_lab`, `TheatreCinematic` (`scripts/gameplay/cinematic.gd`) |
| Plays | When the player uses `CalibrationTerminal` (interactable `cinematic` export) |
| `sequence_id` | `echo_vision_unlocked` (remove the terminal's `dialogue_seq` so it does not play twice) |
| `done_flag` | `pk_ch01_cine_theatre` |
| Length | 34 s |
| Audio | Explore music ducks under the scene; SFX listed below. |

**Set dressing used:** calibration terminal (existing, (0, 0.3, −67.5)), screen at about (0, 1.2, −67.6). Mapping chair at (0, 0, −64.5) facing +Z, emitter ring above it at (0, 3.2, −64.5), radius ~1.4 (*suggested*). Tray with a child-sized headrest pad at (1.4, 0.9, −64.5) (*suggested*, never framed as the subject). At t 0 the player is placed at (0, 0, −66.2) facing −Z (the first cut hides the move).

## Shots
| # | Time (s) | Camera position | Target | FOV | Content |
|---|---|---|---|---|---|
| 1 | 0.0–6.5 | (0, 2.2, −60.6) → (0, 1.9, −62.0) | (0, 1.2, −66.0) | 55 | Slow push from the hall doorway: dead emitter ring and chair in front, Kael at the terminal beyond. Hum, then the broken voice. |
| 2 | 6.5–12.5 | (0.45, 1.55, −66.0) | (0, 1.2, −67.6) | 40 | Over the shoulder onto the screen: "IMPLANT LINK DETECTED", then "SIGNAL DEGRADED. CALIBRATING." |
| 3 | 12.5–16.5 | (2.4, 0.5, −62.8) | (0, 3.2, −64.5) | 60 | Low angle up at the ring: emitters light one by one. |
| 4 | 16.5–19.5 | (1.0, 1.65, −66.9) | (0, 1.6, −66.2) | 35 | Close on Kael's face, side on. Cyan bleed full screen, then down to a trace; 0.3 s camera shake. |
| 5 | 19.5–25.0 | (−1.6, 1.9, −64.6) | (0, 1.2, −67.6) | 45 | Behind-left: Kael, the lit ring over the chair, the screen: "LINK CALIBRATED." then "WELCOME BACK." |
| 6 | 25.0–30.0 | (−1.4, 1.6, −69.3) | (0, 1.55, −66.2) | 40 | From the antechamber side: Kael's face in screen light; chair, lit ring and the tray behind him. |
| 7 | 30.0–34.0 | (0.5, 1.9, −63.0) | (0, 1.5, −70.0) | gameplay | Hold on the gameplay camera pose behind Kael, facing the antechamber doorway; hand over at 34. |

## Lines (`echo_vision_unlocked`, starts at 0.0)
| Time (s) | Speaker | Text |
|---|---|---|
| 0.0 | — | [Humming, closer now.] |
| 3.0 | Voice | ...stay with the sound... |
| 6.5 | Terminal | IMPLANT LINK DETECTED. |
| 9.5 | Terminal | SIGNAL DEGRADED. CALIBRATING. |
| 12.5 | — | [Emitters hum awake, one after another.] |
| 16.5 | — | [A high whine. Kael's breath catches.] |
| 19.5 | Terminal | LINK CALIBRATED. |
| 22.0 | Terminal | WELCOME BACK. |
| 25.0 | Kael | Back. |
| 27.0 | Kael | I don't remember leaving. |

## Events
| Time (s) | Event |
|---|---|
| 0.0 | Place player at (0, 0, −66.2), facing −Z. SFX `terminal_beep`. |
| 6.5 | Terminal screen shows the calibration text (screen material/Label3D swap; matches the subtitles). |
| 12.5 | Emitter ring `AnimationPlayer.play("wake")` (3.5 s, emitters light in sequence). |
| 16.5 | SFX `flicker_sting`; Echo Vision screen overlay 0 → 1 (0.2 s) → 0.3 (2.5 s) → 0 at 19.5. |
| 19.5 | SFX `echo_on`. |
| 34.0 | End: HUD hint "Echo Vision: [Q]" (5 s). |

## Skip / end state
Emitter ring at the end of `wake` (all lit); terminal screen shows "WELCOME BACK."; `echo_vision` unlocked and `ch01_echo_vision_unlocked` set (by the terminal interactable, before the cinematic starts, so a skip cannot lose them); `pk_ch01_cine_theatre` set; player at (0, 0, −66.2) facing −Z with control and the gameplay camera; screen overlay off; Echo Vision hint shown.

## Needs
- GPL-7: `TheatreCinematic` + keys; terminal `cinematic` export; drop its `dialogue_seq`.
- GPL-7b / ART-5: `mapping_chair`, `emitter_ring` (`wake`), terminal screen states, tray with child-sized headrest pad (small prop; not in the ART-5 list, a `clinical_cart` top or simple dressing is enough), `note_mapping` console.
