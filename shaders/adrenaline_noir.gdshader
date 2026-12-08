shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float u_bleach : hint_range(0.0, 1.0) = 0.42;
uniform float u_contrast : hint_range(0.8, 1.8) = 1.24;
uniform float u_pulse_intensity : hint_range(0.0, 1.0) = 0.55;
uniform float u_pulse_speed : hint_range(1.0, 10.0) = 4.8;
uniform float u_aberration : hint_range(0.0, 0.02) = 0.0035;
uniform float u_damage_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 u_crimson_color : source_color = vec4(0.85, 0.08, 0.12, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);

	// Radial edge chromatic aberration (strongest at periphery and surges during hits)
	float ab = u_aberration * (0.35 + dist * 2.2) * (1.0 + u_damage_flash * 2.5);
	vec2 dir = dist > 0.0001 ? normalize(centered) : vec2(0.0);

	float r = texture(screen_texture, uv + dir * ab).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, uv - dir * ab).b;
	vec3 col = vec3(r, g, b);

	// Bleach-bypass high-contrast punch (partial luma desaturation + S-curve grit)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 desat = mix(col, vec3(luma), u_bleach);
	col = clamp((desat - 0.5) * u_contrast + 0.5, 0.0, 1.0);

	// Subtle cool shadows + crisp highlight pop
	float highlight = max(0.0, luma - 0.62);
	col += vec3(0.95, 0.85, 0.72) * highlight * 0.22;

	// Pulsing peripheral crimson heartbeat vignette
	float beat = 0.55 + 0.45 * pow(max(0.0, sin(TIME * u_pulse_speed)), 2.0);
	float vig = smoothstep(0.32, 0.86, dist);
	float crimson_mask = vig * (u_pulse_intensity * beat * 0.65 + u_damage_flash * 0.85);

	// Dark noir edge crush + crimson adrenaline glow
	col *= (1.0 - vig * 0.38);
	col = mix(col, u_crimson_color.rgb, clamp(crimson_mask, 0.0, 0.85));

	COLOR = vec4(col, 1.0);
}
