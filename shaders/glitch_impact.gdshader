shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float u_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float u_slice_count : hint_range(6.0, 48.0) = 22.0;
uniform vec4 u_tint : source_color = vec4(1.0, 0.25, 0.25, 1.0);

float rand(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = floor(TIME * 32.0);

	// Horizontal slice tear
	float band = floor(uv.y * u_slice_count);
	float band_noise = rand(band + t * 1.37);
	float tear_active = step(0.52, band_noise) * u_intensity;
	float shift_x = (rand(band * 2.1 + t) - 0.5) * 0.09 * tear_active;

	vec2 torn_uv = clamp(vec2(uv.x + shift_x, uv.y), vec2(0.0), vec2(1.0));

	// RGB chromatic split
	float rgb_offset = 0.018 * u_intensity;
	float r = texture(screen_texture, clamp(torn_uv + vec2(rgb_offset, 0.0), vec2(0.0), vec2(1.0))).r;
	float g = texture(screen_texture, torn_uv).g;
	float b = texture(screen_texture, clamp(torn_uv - vec2(rgb_offset, 0.0), vec2(0.0), vec2(1.0))).b;
	vec3 col = vec3(r, g, b);

	// Subtle impact static snow + crimson flash edge
	float snow = (rand(dot(uv * 320.0, vec2(12.9898, 78.233)) + t) - 0.5) * 0.35 * u_intensity;
	col += snow;
	col = mix(col, col * u_tint.rgb * 1.35, u_intensity * 0.22);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
