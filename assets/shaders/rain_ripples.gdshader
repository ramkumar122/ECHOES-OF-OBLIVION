shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
// Rain-hit ripples on wet water/concrete. Terrace overlay: base_alpha ~0.3 (sheen + rings). Flooded city: base_alpha 1, big cells.
// Cheap: 9 hashed cells per pixel, no textures, fades out with distance (no aliasing, no cost far away when ring_strength is 0).
uniform vec4 base_color : source_color = vec4(0.012, 0.02, 0.03, 1.0);
uniform float base_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float base_roughness : hint_range(0.0, 1.0) = 0.06;
uniform float cell_size = 0.7;
uniform float speed = 1.1;
uniform float ring_width = 0.07;
uniform float ring_alpha : hint_range(0.0, 1.0) = 0.25;
uniform float normal_strength = 0.35;
uniform float fade_start = 25.0;
uniform float fade_end = 70.0;
varying vec3 wpos;

vec2 hash22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float f = 1.0 - smoothstep(fade_start, fade_end, length(VERTEX));
	vec2 p = wpos.xz / cell_size;
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	vec2 grad = vec2(0.0);
	float ring = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 h = hash22(ip + g);
			float ph = fract(TIME * speed * (0.6 + 0.8 * h.x) + h.y);
			vec2 d = fp - g - h;
			float r = length(d) + 1e-4;
			float t = (r - ph * 0.95) / ring_width;
			float life = (1.0 - ph) * (1.0 - ph);
			float e = exp(-t * t);
			ring += e * life;
			grad += (d / r) * (-2.0 * t * e / ring_width) * life * 0.05;
		}
	}
	ring *= f;
	grad *= f * normal_strength;
	NORMAL_MAP = vec3(grad * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = base_color.rgb;
	ALPHA = clamp(base_alpha + ring * ring_alpha, 0.0, 1.0);
	ROUGHNESS = base_roughness;
	METALLIC = 0.0;
	SPECULAR = 0.9;
}
