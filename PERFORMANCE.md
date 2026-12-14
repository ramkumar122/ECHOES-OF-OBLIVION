# PERFORMANCE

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
