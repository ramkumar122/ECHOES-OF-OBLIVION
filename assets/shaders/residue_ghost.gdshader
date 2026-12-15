shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, unshaded, shadows_disabled;
// Pale cyan, translucent residue figure: fresnel rim, scanline flicker, film grain.
uniform vec4 tint : source_color = vec4(0.62, 0.92, 0.95, 1.0);
uniform float alpha : hint_range(0.0, 1.0) = 0.38;
uniform float rim_power : hint_range(0.5, 6.0) = 2.5;
uniform float scan_density = 90.0;
uniform float scan_speed = 0.6;
uniform float flicker : hint_range(0.0, 1.0) = 0.25;
uniform float grain : hint_range(0.0, 1.0) = 0.25;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	float scan = 0.5 + 0.5 * sin(SCREEN_UV.y * scan_density - TIME * scan_speed * 6.28);
	float flick = 1.0 - flicker * step(0.93, hash(vec2(floor(TIME * 12.0), 3.0)));
	float g = hash(floor(SCREEN_UV * vec2(320.0, 180.0)) + floor(TIME * 24.0)) - 0.5;
	float a = alpha * (0.65 + 0.35 * scan) + rim * 0.45 + g * grain * 0.3;
	ALBEDO = tint.rgb * (0.8 + 0.4 * rim) * flick + g * grain * 0.1;
	ALPHA = clamp(a * flick, 0.0, 0.9);
}
