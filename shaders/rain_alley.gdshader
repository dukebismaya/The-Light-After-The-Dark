shader_type canvas_item;
render_mode unshaded;

uniform float u_rain_intensity : hint_range(0.0, 1.0) = 0.85;
uniform float u_slant : hint_range(-0.5, 0.5) = -0.20;
uniform float u_speed : hint_range(0.5, 5.0) = 2.8;
uniform float u_lightning : hint_range(0.0, 1.0) = 0.0;
uniform float u_mist_intensity : hint_range(0.0, 1.0) = 0.25;
uniform vec4 u_rain_color : source_color = vec4(0.76, 0.86, 0.98, 0.58);
uniform vec4 u_ambient_tint : source_color = vec4(0.95, 0.58, 0.24, 0.14);

float rain_layer(vec2 uv, float scale, float speed_mult, float seed, float width) {
	uv.x -= uv.y * u_slant;
	vec2 st = uv * vec2(scale, scale * 0.13);
	st.y -= TIME * u_speed * speed_mult;

	vec2 id = floor(st);
	vec2 gv = fract(st);

	float n = fract(sin(dot(id + seed, vec2(127.1, 311.7))) * 43758.5453);
	float active = step(0.62, n);
	float x_pos = fract(n * 34.56) * 0.64 + 0.18;

	float width_mask = smoothstep(width, 0.0, abs(gv.x - x_pos));
	float length_mask = smoothstep(0.0, 0.18, gv.y) * smoothstep(1.0, 0.22, gv.y);

	return active * width_mask * length_mask * (0.45 + 0.55 * fract(n * 19.13));
}

void fragment() {
	float near_rain = rain_layer(UV, 42.0, 1.45, 1.7, 0.052);
	float mid_rain = rain_layer(UV, 68.0, 1.05, 5.1, 0.045) * 0.72;
	float far_rain = rain_layer(UV, 96.0, 0.75, 9.3, 0.040) * 0.42;
	float streaks = clamp(near_rain + mid_rain + far_rain, 0.0, 1.0);

	// Warm sodium streetlamp catchlight on rain near upper-left & crimson sheen low-right
	float amber_catch = exp(-length(UV - vec2(0.36, 0.12)) * 2.2);
	float crimson_catch = exp(-length(UV - vec2(0.35, 0.42)) * 3.4) * 0.45;
	vec3 streak_col = mix(u_rain_color.rgb, vec3(1.0, 0.76, 0.42), amber_catch * 0.55);
	streak_col = mix(streak_col, vec3(0.95, 0.25, 0.28), crimson_catch);

	// Low-lying wet alley mist drift
	float mist_wave = sin(UV.x * 5.0 + TIME * 0.35) * 0.5 + 0.5;
	float mist = smoothstep(0.55, 1.0, UV.y) * u_mist_intensity * (0.65 + 0.35 * mist_wave) * u_rain_intensity;

	vec3 base_col = mix(streak_col, vec3(0.92, 0.96, 1.0), u_lightning);
	float rain_alpha = streaks * u_rain_color.a * u_rain_intensity;
	float total_alpha = clamp(rain_alpha + mist * 0.28 + u_lightning * 0.68, 0.0, 1.0);

	// Blend subtle amber fog tint into mist when lightning isn't firing
	base_col = mix(base_col, u_ambient_tint.rgb + vec3(0.18, 0.22, 0.32), mist * (1.0 - streaks) * (1.0 - u_lightning));

	COLOR = vec4(base_col, total_alpha);
}
