// A ring on the ground, a sign or somebody's reach, in the ground's own squares
// (spec v1.56). The mesh is a ring a little wider than the one that shows.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
// Where it begins, of its outer edge.
uniform float inner = 0.9;

varying vec3 world_pos;
varying flat vec3 middle;
varying flat vec2 wide;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
	wide = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 at = world_pos.xz;
	float square = 0.0;
	if (kit_texel > 0.0) {
		vec2 side;
		vec2 texel;
		at += to_texel(at, side, texel);
		square = max(side.x, side.y);
	}
	float r = length((at - middle.xz) / wide);
	// Never thinner than a square, or far off it comes and goes.
	if (r > 1.0 || r < min(inner, 1.0 - square / min(wide.x, wide.y))) {
		discard;
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
