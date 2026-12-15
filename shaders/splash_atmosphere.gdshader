shader_type canvas_item;
render_mode unshaded;

// Lightweight single-pass prestige cinema vignette + subtle animated 35mm film grain (Vega 8 60fps safe)
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float u_vignette_strength : hint_range(0.0, 1.0) = 0.62;
uniform float u_grain_intensity : hint_range(0.0, 0.12) = 0.03;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_texture, uv).rgb;

	// Deep radial cinema vignette focusing attention cleanly on the fractured title logo
	vec2 centered = (uv - 0.5) * vec2(1.18, 1.0);
	float dist = length(centered);
	float vig = 1.0 - smoothstep(0.28, 0.88, dist) * u_vignette_strength;
	col *= vig;

	// Subtle animated 35mm film grain (intensity 0.03)
	float t_step = floor(TIME * 24.0);
	float n = hash12(uv * vec2(1920.0, 1080.0) + vec2(t_step * 17.3, t_step * 31.7)) - 0.5;
	col += vec3(n * u_grain_intensity);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
