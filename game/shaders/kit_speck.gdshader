// A speck in the wind on the four-kit run (spec v1.56): one small square, cold,
// red near Braize's stones, brighter the nearer it is to the ground that draws it in.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"

uniform float glow = 0.5;

varying vec3 stands_at;
varying float alive;

void vertex() {
	stands_at = MODEL_MATRIX[3].xyz;
	alive = COLOR.a;
	// Toward the camera.
	float big = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * big, INV_VIEW_MATRIX[1] * big, INV_VIEW_MATRIX[2] * big, MODEL_MATRIX[3]);
}

void fragment() {
	ALBEDO = to_light(kit_seep_at(stands_at.xz)) * 2.2 * glow * exp(-max(stands_at.y, 0.0) * 0.18);
	// None right in front of the eye.
	ALPHA = alive * step(0.0, stands_at.y) * smoothstep(1.5, 5.0, length(VERTEX));
}
