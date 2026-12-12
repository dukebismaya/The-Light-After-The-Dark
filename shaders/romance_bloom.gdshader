shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

// 0.0 = Warm Amber Intimate, 1.0 = Sultry Crimson-Indigo Night
uniform float u_mood_blend : hint_range(0.0, 1.0) = 0.0;
uniform float u_bloom_strength : hint_range(0.0, 0.8) = 0.34;
uniform float u_vignette : hint_range(0.0, 0.8) = 0.36;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_texture, uv).rgb;

	// Gentle breathing luma
	float breath = 1.0 + sin(TIME * 1.15) * 0.035;
	col *= breath;

	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float glow = max(0.0, luma - 0.52);

	vec3 warm_amber = vec3(1.0, 0.78, 0.52);
	vec3 sultry_crimson = vec3(0.88, 0.30, 0.48);
	vec3 tint = mix(warm_amber, sultry_crimson, u_mood_blend);

	col += tint * glow * u_bloom_strength;
	col = mix(col, col * tint, 0.12);

	float dist = length(uv - vec2(0.5));
	float vig = smoothstep(0.32, 0.90, dist);
	vec3 vig_col = mix(vec3(0.10, 0.06, 0.04), vec3(0.09, 0.04, 0.12), u_mood_blend);
	col = mix(col, vig_col, vig * u_vignette);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
