shader_type canvas_item;
render_mode unshaded;

// Masks gritty wet-brick masonry texture directly inside crisp font glyphs!
uniform sampler2D u_brick_tex : repeat_enable, filter_linear;
uniform float u_brick_scale : hint_range(0.5, 6.0) = 3.2;
uniform float u_glint_pos : hint_range(-0.5, 1.5) = 0.5;
uniform vec4 u_tint : source_color = vec4(0.95, 0.92, 0.88, 1.0);

void fragment() {
	// Keep exact antialiased font alpha from Label modulation without squaring it
	float alpha = COLOR.a;
	// Sample brick masonry across screen-space coordinates so brick grain is crisp & uniform across all letters
	vec2 brick_uv = SCREEN_UV * vec2(u_brick_scale * 1.777, u_brick_scale);
	float grain = texture(u_brick_tex, brick_uv).r;
	float masonry = smoothstep(0.16, 0.84, grain);

	// Subtle sweeping warm-silver rim glint across the textured brick lettering
	float sweep = exp(-pow((SCREEN_UV.x - u_glint_pos) * 6.5, 2.0)) * 0.36;

	vec3 col = u_tint.rgb * mix(0.32, 1.24, masonry) + vec3(0.98, 0.88, 0.76) * sweep;
	COLOR = vec4(clamp(col, 0.0, 1.0), alpha);
}
