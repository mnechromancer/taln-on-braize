// Where somebody stands: the ground under them is dark, in the ground's own
// squares (spec v1.56). KitPlace lays one under everybody; the instance's
// colour says how dark.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://shaders/kit_pixels.gdshaderinc"

varying vec3 world_pos;
varying flat vec3 middle;
varying flat float wide;
varying flat float dark;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
	wide = length(MODEL_MATRIX[0].xyz);
	dark = COLOR.a;
}

void fragment() {
	vec2 at = world_pos.xz;
	if (kit_texel > 0.0) {
		vec2 side;
		vec2 texel;
		at += to_texel(at, side, texel);
	}
	// Two steps: dark between the feet, half as dark round them.
	float r = distance(at, middle.xz) / wide * 1.25;
	if (r > 1.0) {
		discard;
	}
	ALBEDO = vec3(pow(1.0 - dark * (r < 0.6 ? 1.0 : 0.5), 2.2));
}
