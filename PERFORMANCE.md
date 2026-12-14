# PERFORMANCE

## Phase 2 close: service hall with both drones (2026-12-14, QA-3)
- Machine: Apple M4 (Apple9), 16 GB, macOS 27.2.1, Godot 4.8.stable, Metal 4.0, Forward+. Default project settings, no quality preset yet. Window 1920x1080 on a 2560x1440 display.
- Scene: `ch01_lab.tscn`, player teleported to the service hall (0, 0.1, -42), 2 maintenance drones patrolling/alerting (they see and shoot the player; player health is topped up each frame so the walk continues). 120 warmup + 600 measured frames, player walks and the camera turns.
- Script: `tools/benchmarks/bench_lab.gd` (also saves phase2_lab_spawn/hall/echo_vision.png, then measures 120 more frames with Echo Vision on).

| Run | Avg FPS | Avg ms | p50 | p99 | Worst ms | Frames > 33 ms |
|---|---|---|---|---|---|---|
| vsync off, run A | 168.4 | 5.94 | 5.56 | 13.81 | 15.74 | 0 |
| vsync off, run B | 154.4 | 6.48 | 6.25 | 10.22 | 13.27 | 0 |
| vsync off, run C | 152.5 | 6.56 | 6.25 | 11.91 | 14.66 | 0 |
| vsync on | 144.0 | 6.94 | 6.94 | 6.94 | 7.02 | 0 |

Hall counters across runs: draw calls 11-29, objects 68-85, primitives 4,040-43,628 (varies with what the drones light/shoot), static memory 74.2 MB, video memory 334.1 MB, texture memory 103.5 MB. (Phase 1 lab only: 13 draw calls, 8,082 primitives, 69.1 MB static.)
Echo Vision on (frames 30-150): 133.8-150.2 FPS avg, worst 13.4 ms, draw calls 19-33.

Result: 60 FPS target at 1080p is met with more than 2x headroom (~145-165 FPS on this machine). The display is 144 Hz-class, so the vsync number is its cap. The 30 FPS fallback is not needed. No optimization was made, so no before/after.

### Hitch re-check (Phase 1: one 65-101 ms frame)
Cause found: the old benchmark saved a 1080p PNG in the middle of the measured window, and `root.get_texture().get_image().save_png` costs about 120-140 ms. The same ~125-142 ms spike appears in the Phase 2 script on the screenshot frame, and when screenshots are moved outside the measured window the worst frame is 13-16 ms and 0 frames exceed 33 ms. So the hitch was the measurement, not the game. First-use shader compile (Echo Vision first toggle) was not separately isolated; its first frame is hidden inside the screenshot frame, not measured. Steady-state Echo frames are fine.

## Phase 1 baseline: ch01_lab (2026-12-14)
- Machine: Apple M4 (Apple9, 8-core GPU), 16 GB, macOS 27.2.1, Godot 4.8.stable, Metal 4.0, Forward+ renderer.
- Scene: `res://scenes/chapters/ch01_lab/ch01_lab.tscn` (greybox + env: AgX, glow, fog, volumetric fog, 7 lights). Default project settings, no quality preset exists yet.
- Window: 1920x1080 windowed (viewport 1920x1080). Display is 2560x1440.
- Script: `tools/benchmarks/bench_lab.gd`. 120 warmup frames, then 600 frames while the player walks forward and the camera turns. Frame time is from process delta (not Performance.TIME_PROCESS).

```
godot --path . --windowed --resolution 1920x1080 -s res://tools/benchmarks/bench_lab.gd -- [novsync] [out=/abs/dir]
```

| Run | Avg FPS | Avg ms | p50 ms | p99 ms | Worst ms |
|---|---|---|---|---|---|
| vsync on | 140.7 | 7.11 | 6.94 | 7.14 | 100.97 |
| vsync off | 157.0 | 6.37 | 6.94 | 7.24 | 65.28 |

Other numbers (identical in both runs): draw calls 13, objects 13, primitives 8082, static memory 69.1 MB, video memory 334.1 MB (texture 119.8 MB).

Result: far above the 60 FPS target at 1080p. Vsync-on average of ~141 FPS is below vsync-off, so the display is probably high-refresh; not confirmed. p50 is 6.94 ms in both runs, so vsync-off numbers may be capped by something else (the headless-style script loop); do not read 157 as the true uncapped ceiling.
Worst-frame spikes of 65-101 ms occur once (likely first-use shader/pipeline compile, not verified). Not investigated, since the average is ample.
Screenshot of the same run: `tools/benchmarks/lab_screenshot.png`.

No optimizations were made this round (nothing below target), so no before/after.
