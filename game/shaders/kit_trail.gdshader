// The ribbon behind what flies on the four-kit run (spec v1.56), for Trail3D:
// its own colour, brighter than white in the middle, so the glow takes it up.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform float power = 1.6;

void vertex() {
	// Toward the camera: CUSTOM0 has the way it goes and how wide it is.
	if (dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.0) {
		vec3 eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		VERTEX += CUSTOM0.w * normalize(cross(VERTEX - eye, CUSTOM0.xyz));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * power;
	ALPHA = COLOR.a;
}
