# Cinematic — ch01_opening (Beat 1, Thaw)

Owner: creative-agent. Built by GPL-7 (camera/AnimationPlayer) and GPL-7b (props). Coordinates are `ch01_lab` footprint metres (−Z forward, floor y 0). Positions marked *suggested* are not in the frozen footprints; adjust the shot targets if the prop lands elsewhere.

| Field | Value |
|---|---|
| Scene / node | `ch01_lab`, `OpeningCinematic` (`scripts/gameplay/cinematic.gd`) |
| Plays | New Game only (not after Continue/Retry) |
| `sequence_id` | `opening` (then bark `thaw` when control returns) |
| `done_flag` | `pk_ch01_cine_opening` |
| Length | 40 s |
| Audio | Ambience `lab_hum` (lab MusicZone). No music until control returns. |

**Set dressing used:** Kael's pod at (−2.5, 0, 6.2), front −Z (*suggested*; the existing `PodLabel` interactable at (−2.5, 0.3, 5.5) is its front status screen). Player spawn (0, 0, 4), facing −Z. Other eleven pods in the south row and along the side walls (*suggested*). Wall clock frozen at 03:12 on the south wall at (2.5, 3.0, 7.9) (*suggested*).

## Shots
FOV is vertical degrees. "→" = linear move over the shot. Shots 1–5 are Kael's point of view from inside the pod.

| # | Time (s) | Camera position | Target | FOV | Content |
|---|---|---|---|---|---|
| 1 | 0.0–4.0 | (−2.5, 1.55, 6.4) | (−2.5, 1.4, 2.0) | 60 | Black; fade in 3.0–4.0 through frosted pod glass. Red emergency pulse beyond. |
| 2 | 4.0–13.0 | (−2.5, 1.55, 6.4), breathing drift ±0.02 | (−2.5, 1.4, 2.0) | 60 | Status text glows on the inside of the glass; the ward is a blur. |
| 3 | 13.0–17.0 | hold | hold | 60 | Hatch swings open, frost vents and clears; the ward sharpens. |
| 4 | 17.0–23.5 | (−2.5, 1.55, 6.4) → (−2.4, 1.5, 5.4) | (−2.5, 1.5, −8.0) | 60 | Kael leans out toward the sealed ward door. |
| 5 | 23.5–26.5 | (−2.4, 1.5, 5.4) → (−1.8, 0.7, 4.8) in 0.6 s, roll 10°, hold | (−1.0, 0.4, 2.0) | 65 | Stumble to his knees. Dip to black 26.2–26.5 (hides the cut). |
| 6 | 26.5–32.5 | (3.5, 0.9, 0.5) | (−1.2, 1.0, 5.0) | 50 | Low wide: Kael standing hunched at spawn, open pod behind him, frost on the floor, other pods dark. |
| 7 | 32.5–37.0 | (0, 2.2, −3.0) | pan (−6.5, 1.3, 6.2) → (2.5, 3.0, 7.9) | 50 | Pan along the pod row (nine open and empty, two sealed and frosted) and up to the clock at 03:12. |
| 8 | 37.0–40.0 | (0.5, 1.9, 7.2) | (0.5, 1.6, 0.0) | gameplay | Gameplay camera pose behind Kael; hand over to the SpringArm camera. |

## Lines (`opening`, starts at 0.0; durations from `resources/dialogues/ch01.json`)
| Time (s) | Speaker | Text |
|---|---|---|
| 0.0 | — | [Dripping water. A slow mechanical pulse.] |
| 4.0 | Pod | REVIVE HOLD RELEASED. |
| 7.0 | Pod | AUTHORIZATION: REMOTE. |
| 10.0 | Pod | BEGINNING THAW. |
| 13.0 | — | [Seals crack. Frost vents with a hiss.] |
| 17.0 | Pod | OCCUPANT VITALS WITHIN TOLERANCE. |
| 20.5 | Pod | NOTIFYING WARD STAFF. |
| 23.5 | — | [A gasp. Coughing.] |
| 26.5 | Pod | NO STAFF RESPONSE. |
| 30.0 | Pod | RETRYING. |

After the cinematic `finished`: play bark `thaw` ("Easy." / "Legs work. Mostly."), then the look/move hint.

## Events (call/method tracks in animation `play`)
| Time (s) | Event |
|---|---|
| 0.0 | Hide the player's `Model` (Kael is inside the pod until shot 6). |
| 13.0 | Kael's pod `AnimationPlayer.play("open")` (frost particles + `pod_hiss` hook in `stasis_pod.tscn`). |
| 23.6 | SFX `land` (knees on the floor). |
| 26.5 | Show the player's `Model` (standing idle at spawn). |
| 37.0 | Camera blend to the gameplay camera pose. |

## Skip / end state
Kael's pod at the end of `open` (hatch open, frost particles stopped); player `Model` visible at (0, 0, 4) facing −Z; gameplay camera current; controls on; `pk_ch01_cine_opening` set; bark `thaw` plays; `StartCheckpoint` saves `ch01_awake` as before.

## Needs
- GPL-7: `OpeningCinematic` node + camera keys above; New-Game-only start; `thaw` after `finished`.
- GPL-7b / ART-5: `stasis_pod` (`open`, frost particles, `pod_hiss`), pod glass frost material, `wall_clock` (03:12), other pods.
