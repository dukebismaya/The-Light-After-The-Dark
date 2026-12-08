shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform vec4 u_shadow_tint : source_color = vec4(0.06, 0.10, 0.20, 1.0);
uniform vec4 u_highlight_tint : source_color = vec4(1.0, 0.82, 0.58, 1.0);
uniform float u_tint_strength : hint_range(0.0, 0.5) = 0.16;
uniform float u_vignette : hint_range(0.0, 1.0) = 0.48;
uniform float u_bloom_lift : hint_range(0.0, 0.6) = 0.22;
uniform float u_contrast : hint_range(0.8, 1.4) = 1.08;
uniform float u_grain : hint_range(0.0, 0.1) = 0.025;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_texture, uv).rgb;

	// Contrast & luma
	col = clamp((col - 0.5) * u_contrast + 0.5, 0.0, 1.0);
	float luma = dot(col, vec3(0.299, 0.587, 0.114));

	// Split-tone noir grading (cool shadows, warm highlights)
	vec3 split_grade = mix(u_shadow_tint.rgb, u_highlight_tint.rgb, smoothstep(0.18, 0.82, luma));
	col = mix(col, col * (0.65 + split_grade * 0.7), u_tint_strength);

	// Soft single-pass highlight bloom lift
	float lift = max(0.0, luma - 0.60);
	col += u_highlight_tint.rgb * lift * u_bloom_lift;

	// Cinematic vignette
	float dist = length(uv - vec2(0.5));
	float vig = smoothstep(0.36, 0.92, dist);
	col *= (1.0 - vig * u_vignette);

	// Ultra-light animated film grain
	if (u_grain > 0.001) {
		float g = hash12(uv * vec2(640.0, 360.0) + fract(TIME * 17.3)) - 0.5;
		col += g * u_grain;
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
