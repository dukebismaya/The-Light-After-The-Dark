shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform vec2 u_beam_center = vec2(0.5, 0.5);
uniform float u_beam_radius : hint_range(0.1, 0.7) = 0.28;
uniform float u_darkness : hint_range(0.0, 0.98) = 0.86;
uniform float u_flicker : hint_range(0.0, 0.25) = 0.05;
uniform vec4 u_beam_tint : source_color = vec4(1.0, 0.94, 0.80, 1.0);
uniform vec4 u_shadow_tint : source_color = vec4(0.04, 0.07, 0.14, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_texture, uv).rgb;

	// Subtle handheld wavering light cone
	vec2 sway = vec2(sin(TIME * 0.9) * 0.018, cos(TIME * 1.25) * 0.014);
	vec2 delta = (uv - (u_beam_center + sway)) * vec2(1.777, 1.0); // 16:9 circular aspect correction
	float dist = length(delta);

	// Faint electrical flicker
	float flick = 1.0 - u_flicker * (0.5 + 0.5 * sin(TIME * 27.0) * sin(TIME * 11.3));
	float cone = smoothstep(u_beam_radius * 1.45, u_beam_radius * 0.35, dist) * flick;

	vec3 lit = col * u_beam_tint.rgb * 1.15;
	vec3 dark = mix(col * (1.0 - u_darkness), u_shadow_tint.rgb * 0.25, 0.5);
	vec3 final_col = mix(dark, lit, clamp(cone, 0.0, 1.0));

	COLOR = vec4(clamp(final_col, 0.0, 1.0), 1.0);
}
