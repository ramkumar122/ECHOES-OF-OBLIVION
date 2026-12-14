shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 tint : source_color = vec3(0.65, 0.95, 1.0);

void fragment() {
	vec3 c = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 fx = mix(c, vec3(g), 0.85) * tint;
	float vig = smoothstep(0.85, 0.3, distance(SCREEN_UV, vec2(0.5)));
	fx *= mix(0.45, 1.0, vig);
	COLOR = vec4(mix(c, fx, strength), 1.0);
}
