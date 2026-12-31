// The ribbon behind what flies on the four-kit run (spec v1.56), for Trail3D: in
// squares of the ground's size that drop out one after another (P2-48), its
// middle its core's colour while it is new.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 core : source_color = vec3(1.0);

const float IN_THE_EYE = 0.028;

varying vec3 at_view;

void vertex() {
	// Toward the camera: CUSTOM0 has the way it goes and how wide it is.
	if (dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.0) {
		vec3 eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		// One that goes past close to the eye would be a slab over half of the picture:
		// never wider than a twentieth of its height.
		float most = IN_THE_EYE * length(VERTEX - eye) * 1.732 / abs(PROJECTION_MATRIX[1][1]);
		VERTEX += clamp(CUSTOM0.w, -most, most) * normalize(cross(VERTEX - eye, CUSTOM0.xyz));
	}
	at_view = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 on = vec2(dot(at_view, INV_VIEW_MATRIX[0].xyz), dot(at_view, INV_VIEW_MATRIX[1].xyz));
	vec2 side = vec2(0.02);
	vec2 texel = floor(on / side);
	if (kit_texel > 0.0) {
		to_texel(on, side, texel);
	}
	// It breaks up in chips, as stone does, not in single squares.
	float much = COLOR.a;
	if (chip(mod(texel, 512.0) + 512.0).x > much * 1.3) {
		discard;
	}
	ALBEDO = to_light(much > 0.62 ? to_screen(core) : to_screen(COLOR.rgb));
}
