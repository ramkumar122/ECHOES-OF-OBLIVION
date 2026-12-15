shader_type sky;
// Static overcast rain night: dark zenith, paler horizon, soft cloud mass, a moon glow behind it. No TIME -> rendered once, free at runtime.
uniform vec3 zenith : source_color = vec3(0.006, 0.01, 0.02);
uniform vec3 horizon : source_color = vec3(0.09, 0.125, 0.16);
uniform vec3 ground : source_color = vec3(0.01, 0.014, 0.02);
uniform vec3 moon_dir = vec3(-0.35, 0.45, -0.82);
uniform vec3 moon_color : source_color = vec3(0.55, 0.68, 0.9);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.7;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 5; i++) { s += a * vnoise(p); p = p * 2.03 + 11.7; a *= 0.5; }
	return s;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col = h >= 0.0 ? mix(horizon, zenith, pow(clamp(h, 0.0, 1.0), 0.35)) : mix(horizon, ground, smoothstep(0.0, 0.25, -h));
	vec2 uv = d.xz / (abs(h) + 0.22) * 1.6;
	float c = smoothstep(1.0 - cloud_cover, 1.0, fbm(uv) * 1.35);
	float m = max(dot(d, normalize(moon_dir)), 0.0);
	float glow = pow(m, 400.0) * 0.6 + pow(m, 24.0) * 0.12;
	col += moon_color * glow * (1.0 - c * 0.8);
	col = mix(col, col * 0.55 + vec3(0.01, 0.015, 0.02), c * smoothstep(-0.05, 0.25, h));
	COLOR = col;
}
