shader_type canvas_item;
render_mode unshaded;

// Lightweight single-pass Living CG / BG shader (no screen_texture read — Rule 1 compliant!).
// u_mode: 0 = Off/Neutral, 1 = Alley Wet Neon Flicker, 2 = Hilltop Moonlight Drift, 3 = Morning Sunbeams & Smoke
uniform int u_mode = 1;
uniform float u_intensity : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec2 uv = UV;

	// Subtle organic distortion only where appropriate
	if (u_mode == 3 && u_intensity > 0.01) {
		// Gentle upward warm smoke / sunlit dust convection shimmer on right/center
		float smoke_mask = smoothstep(0.15, 0.85, uv.x) * smoothstep(0.95, 0.10, uv.y);
		float wave = sin(uv.y * 18.0 - TIME * 1.45 + uv.x * 6.0) * 0.0014 * u_intensity * smoke_mask;
		uv.x = clamp(uv.x + wave, 0.0, 1.0);
	}

	vec4 tex = texture(TEXTURE, uv);
	vec3 col = tex.rgb;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));

	if (u_mode == 1 && u_intensity > 0.01) {
		// ALLEYWAY: Flickering NEIGIN crimson neon + warm sodium streetlight wet reflection pulse
		float neon_flicker = 0.72 + 0.28 * sin(TIME * 3.8) * (0.8 + 0.2 * sin(TIME * 23.0));
		float red_zone = exp(-length(uv - vec2(0.35, 0.36)) * 2.6);
		float amber_zone = exp(-length(uv - vec2(0.38, 0.12)) * 2.2);
		float wet_sheen = smoothstep(0.45, 0.95, luma);

		col += vec3(0.55, 0.08, 0.10) * red_zone * neon_flicker * (0.14 + wet_sheen * 0.18) * u_intensity;
		col += vec3(0.65, 0.36, 0.08) * amber_zone * (0.85 + 0.15 * sin(TIME * 2.1)) * (0.12 + wet_sheen * 0.16) * u_intensity;
	} else if (u_mode == 2 && u_intensity > 0.01) {
		// HILLTOP NIGHT: Slow drifting cloud-shadow waves + breathing silver moonlight highlights
		float cloud_wave = 0.5 + 0.5 * sin(uv.x * 3.8 + uv.y * 1.4 - TIME * 0.38);
		float cloud_shadow = mix(0.86, 1.06, cloud_wave);
		float moon_glint = smoothstep(0.52, 0.96, luma) * (0.65 + 0.35 * sin(TIME * 1.3));
		col *= mix(1.0, cloud_shadow, u_intensity * 0.85);
		col += vec3(0.22, 0.30, 0.44) * moon_glint * 0.18 * u_intensity;
	} else if (u_mode == 3 && u_intensity > 0.01) {
		// MORNING APARTMENT: Warm golden diagonal sunbeams pulsing gently across blinds
		float diag = uv.x * 0.72 - uv.y * 0.58;
		float ray1 = pow(0.5 + 0.5 * sin(diag * 22.0 + TIME * 0.42), 3.0);
		float ray2 = pow(0.5 + 0.5 * sin(diag * 11.0 - TIME * 0.25), 2.0);
		float sun_mask = smoothstep(0.85, 0.05, uv.x) * smoothstep(0.95, 0.05, uv.y);
		float glow = (ray1 * 0.55 + ray2 * 0.45) * sun_mask * (0.75 + 0.25 * sin(TIME * 0.9));
		col += vec3(0.42, 0.28, 0.10) * glow * 0.26 * u_intensity;
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), tex.a);
}
