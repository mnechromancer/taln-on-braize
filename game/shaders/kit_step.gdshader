// A step on the ice, seen from below (spec v1.56): a soft light in the colour of whose it is.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = COLOR.rgb;
	ALPHA = pow(clamp(1.0 - r, 0.0, 1.0), 1.6);
}
