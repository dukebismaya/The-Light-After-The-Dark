shader_type canvas_item;
render_mode unshaded;

// Lightweight single-pass 2-ring 13-tap cinema bokeh blur for glassmorphic pre-CG scene intros!
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float u_blur_amount : hint_range(0.0, 1.0) = 0.0;
uniform float u_dim : hint_range(0.0, 0.6) = 0.24;
uniform vec4 u_warm_tint : source_color = vec4(1.0, 0.90, 0.72, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	float r = u_blur_amount * 0.013;
	vec2 px = vec2(r, r * 1.777);
	vec2 hpx = px * 0.48;

	// Center + inner 4-tap ring + outer 8-tap circle (creamy smooth out-of-focus lens blur, zero ghosting)
	vec3 c = texture(screen_texture, uv).rgb * 0.16;
	c += texture(screen_texture, clamp(uv + vec2(hpx.x, 0.0), vec2(0.0), vec2(1.0))).rgb * 0.09;
	c += texture(screen_texture, clamp(uv - vec2(hpx.x, 0.0), vec2(0.0), vec2(1.0))).rgb * 0.09;
	c += texture(screen_texture, clamp(uv + vec2(0.0, hpx.y), vec2(0.0), vec2(1.0))).rgb * 0.09;
	c += texture(screen_texture, clamp(uv - vec2(0.0, hpx.y), vec2(0.0), vec2(1.0))).rgb * 0.09;

	c += texture(screen_texture, clamp(uv + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).rgb * 0.06;
	c += texture(screen_texture, clamp(uv - vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).rgb * 0.06;
	c += texture(screen_texture, clamp(uv + vec2(0.0, px.y), vec2(0.0), vec2(1.0))).rgb * 0.06;
	c += texture(screen_texture, clamp(uv - vec2(0.0, px.y), vec2(0.0), vec2(1.0))).rgb * 0.06;
	c += texture(screen_texture, clamp(uv + vec2(px.x, px.y) * 0.72, vec2(0.0), vec2(1.0))).rgb * 0.06;
	c += texture(screen_texture, clamp(uv + vec2(-px.x, px.y) * 0.72, vec2(0.0), vec2(1.0))).rgb * 0.06;
	c += texture(screen_texture, clamp(uv + vec2(px.x, -px.y) * 0.72, vec2(0.0), vec2(1.0))).rgb * 0.06;
	c += texture(screen_texture, clamp(uv + vec2(-px.x, -px.y) * 0.72, vec2(0.0), vec2(1.0))).rgb * 0.06;

	c = mix(c, c * u_warm_tint.rgb, u_blur_amount * 0.22);
	c *= (1.0 - u_dim * u_blur_amount);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
