// Where the storm doesn't reach (KitStorm, spec v1.72): a pale patch on the
// ground behind what stands there, in the ground's squares, with an edge of dashes.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 color : source_color = vec3(0.6, 0.8, 1.0);

varying vec3 world_pos;
varying flat vec2 size;
varying flat vec3 middle;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	middle = MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec2 at = world_pos.xz;
	vec2 side = vec2(0.0);
	vec2 texel = vec2(0.0);
	if (kit_texel > 0.0) {
		at += to_texel(at, side, texel);
	}
	vec2 in_by = size * 0.5 - abs(at - middle.xz);
	float near = min(in_by.x, in_by.y);
	float along = in_by.x < in_by.y ? at.y : at.x;
	float dash = step(0.35, fract(along * 0.9 + TIME * 0.6));
	float edge = step(near, max(0.11, side.x * 1.5)) * dash;
	ALBEDO = color;
	ALPHA = max(edge * 0.95, 0.16 + 0.1 * step(0.5, fract((at.x + at.y) * 0.7)));
}
