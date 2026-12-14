shader_type spatial;
render_mode unshaded, depth_test_disabled, blend_add, cull_back;

uniform vec4 color : source_color = vec4(0.3, 0.9, 1.0, 1.0);
uniform float rim_power : hint_range(0.5, 6.0) = 2.0;
uniform float intensity : hint_range(0.0, 4.0) = 1.5;

void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	ALBEDO = color.rgb * intensity * (0.15 + fres);
	ALPHA = color.a;
}
