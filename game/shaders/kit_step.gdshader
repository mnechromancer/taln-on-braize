// A step on the ice, seen from below (spec v1.56): light in the colour of whose
// it is, in the ice's own squares and three steps, as everything else there.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

#include "res://shaders/kit_pixels.gdshaderinc"

varying vec3 world_pos;
varying flat vec3 middle;
varying flat float wide;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
	wide = length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	vec2 at = world_pos.xz;
	if (kit_texel > 0.0) {
		vec2 side;
		vec2 texel;
		at += to_texel(at, side, texel);
	}
	float r = distance(at, middle.xz) / wide;
	if (r > 0.9) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ALPHA = r < 0.35 ? 0.8 : (r < 0.62 ? 0.35 : 0.12);
}
