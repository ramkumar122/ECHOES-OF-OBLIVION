# Asset Manifest

No third-party assets yet. Chapter 1 lighting (`scenes/chapters/ch01_lab/ch01_lab_env.tscn`) uses only built-in Godot nodes and resources.

| Path | Source/creator | License | Modifications |
|---|---|---|---|
| scenes/chapters/ch01_lab/ch01_lab_env.tscn | Original (built-in Godot nodes) | Project license | n/a |
| scenes/chapters/ch01_lab/ch01_lab_env.tscn (re-lit 2026-12-14: lab, corridor, service hall, end room) | Original (built-in Godot nodes) | Project license | Ambient/exposure raised, volumetric fog removed, red pulse 3 s loop, hall + end-room lights added |
| assets/shaders/echo_highlight.gdshader | Original | Project license | Spatial, unshaded, additive fresnel rim; uniform `color` |
| assets/shaders/echo_vision_screen.gdshader | Original | Project license | canvas_item over screen_texture; uniform `strength` 0..1 |
