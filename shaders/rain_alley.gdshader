shader_type canvas_item;
render_mode unshaded;

uniform float u_rain_intensity : hint_range(0.0, 1.0) = 0.8;
uniform float u_slant : hint_range(-0.5, 0.5) = -0.18;
uniform float u_speed : hint_range(0.5, 5.0) = 2.6;
uniform float u_lightning : hint_range(0.0, 1.0) = 0.0;
uniform vec4 u_rain_color : source_color = vec4(0.74, 0.84, 0.96, 0.55);

float rain_layer(vec2 uv, float scale, float speed_mult, float seed) {
	uv.x -= uv.y * u_slant;
	vec2 st = uv * vec2(scale, scale * 0.14);
	st.y -= TIME * u_speed * speed_mult;

	vec2 id = floor(st);
	vec2 gv = fract(st);

	float n = fract(sin(dot(id + seed, vec2(127.1, 311.7))) * 43758.5453);
	float active = step(0.64, n);
	float x_pos = fract(n * 34.56) * 0.6 + 0.2;

	float width_mask = smoothstep(0.055, 0.0, abs(gv.x - x_pos));
	float length_mask = smoothstep(0.0, 0.2, gv.y) * smoothstep(1.0, 0.2, gv.y);

	return active * width_mask * length_mask * (0.5 + 0.5 * fract(n * 19.13));
}

void fragment() {
	float near_rain = rain_layer(UV, 48.0, 1.35, 1.7);
	float far_rain = rain_layer(UV, 82.0, 0.85, 9.3) * 0.55;
	float streaks = clamp(near_rain + far_rain, 0.0, 1.0);

	vec3 base_col = mix(u_rain_color.rgb, vec3(0.90, 0.95, 1.0), u_lightning);
	float alpha = clamp(streaks * u_rain_color.a * u_rain_intensity + u_lightning * 0.65, 0.0, 1.0);

	COLOR = vec4(base_col, alpha);
}