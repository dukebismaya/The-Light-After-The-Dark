shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

// Concussed / Drunken double-vision smear (0.0 = crystal clear, 1.0 = severe concussion)
uniform float u_drunk_blur : hint_range(0.0, 1.0) = 0.0;
// Eyelid / tunnel blackout mask (0.0 = open, 0.88 = barely squinting, 1.0 = eyes shut black)
uniform float u_tunnel_mask : hint_range(0.0, 1.0) = 0.0;
// Peripheral crimson blood haze (0.0 = none, 1.0 = heavy bloodied vision)
uniform float u_blood_overlay : hint_range(0.0, 1.0) = 0.0;
// Rhythmic heartbeat vignette pulse (Beat 1.5 stagger walk)
uniform float u_heartbeat_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float u_heartbeat_speed : hint_range(1.0, 12.0) = 5.4;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);

	// 1. Organic drunken sway + radial chromatic double-vision smear
	vec2 sway = vec2(sin(TIME * 2.1), cos(TIME * 1.65)) * 0.014 * u_drunk_blur;
	vec2 smear = centered * 0.032 * u_drunk_blur;
	float chroma = (0.004 + dist * 0.018) * u_drunk_blur;

	vec2 uv_a = clamp(uv + sway, vec2(0.0), vec2(1.0));
	vec2 uv_b = clamp(uv - sway * 1.35 + smear, vec2(0.0), vec2(1.0));
	vec2 uv_c = clamp(uv - smear * 0.85, vec2(0.0), vec2(1.0));

	vec3 c1 = vec3(
		texture(screen_texture, clamp(uv_a + vec2(chroma, 0.0), vec2(0.0), vec2(1.0))).r,
		texture(screen_texture, uv_a).g,
		texture(screen_texture, clamp(uv_a - vec2(chroma, 0.0), vec2(0.0), vec2(1.0))).b
	);
	vec3 c2 = texture(screen_texture, uv_b).rgb;
	vec3 c3 = texture(screen_texture, uv_c).rgb;

	vec3 col = mix(c1, (c1 * 0.45 + c2 * 0.35 + c3 * 0.20), u_drunk_blur);

	// Subtle concussed contrast crush
	col = clamp((col - 0.5) * (1.0 + u_drunk_blur * 0.18) + 0.5, 0.0, 1.0);

	// 2. Heartbeat rhythmic lub-dub pulse (Beat 1.5)
	float beat_wave = pow(max(0.0, sin(TIME * u_heartbeat_speed)), 4.0)
		+ 0.55 * pow(max(0.0, sin(TIME * u_heartbeat_speed - 0.85)), 6.0);
	float hb = clamp(beat_wave, 0.0, 1.0) * u_heartbeat_pulse;

	// 3. Blood overlay along outer edges
	float blood_ring = smoothstep(0.24, 0.84, dist) * clamp(u_blood_overlay + hb * 0.55, 0.0, 1.0);
	col = mix(col, vec3(0.52, 0.03, 0.05), blood_ring * 0.78);

	// 4. Heavy oval eyelid / tunnel blackout mask (squints vertically as u_tunnel_mask approaches 1.0)
	float oval_y_scale = mix(1.0, 2.8, u_tunnel_mask);
	float oval_dist = length(vec2(centered.x * 1.15, centered.y * oval_y_scale));
	float open_radius = mix(1.15, 0.02, u_tunnel_mask);
	float feather = mix(0.32, 0.08, u_tunnel_mask);
	float tunnel_vis = 1.0 - smoothstep(open_radius - feather, open_radius + feather, oval_dist);
	// Fully black when u_tunnel_mask >= 0.99
	tunnel_vis *= (1.0 - smoothstep(0.96, 1.0, u_tunnel_mask));
	// Heartbeat slightly squeezes vignette inward on each pulse
	tunnel_vis *= (1.0 - smoothstep(0.28, 0.88, dist) * hb * 0.45);

	col *= clamp(tunnel_vis, 0.0, 1.0);
	COLOR = vec4(col, 1.0);
}
