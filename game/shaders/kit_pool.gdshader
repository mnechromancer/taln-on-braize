// The Well on the four-kit run (P2-48): Stormlight in a pool, in the ground's
// squares. Rings go out over it one step at a time; the less is left, the more
// of it is dark; it turns their colour when they strike it.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform vec3 theirs : source_color = vec3(1.0);
uniform float wide = 3.6;
uniform float full = 1.0;
uniform float struck = 0.0;

varying vec3 world_pos;
varying flat vec3 middle;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec2 at = world_pos.xz;
	vec2 side = vec2(0.02);
	vec2 texel = floor(at / side);
	if (kit_texel > 0.0) {
		at += to_texel(at, side, texel);
	}
	vec2 off = at - middle.xz;
	float r = length(off);
	float slow = floor(TIME * 10.0) / 10.0;
	float rings = sin(r * 5.2 - slow * 2.6 + 1.3 * sin(atan(off.y, off.x) * 3.0 + slow * 0.4));
	float broken = texel_number(floor(texel / vec2(5.0, 2.0)));
	float much = 0.55 + 0.3 * rings * (0.5 + 0.5 * broken) - 0.75 * (1.0 - full) * smoothstep(0.0, wide, r);
	much += 0.5 * smoothstep(wide - 0.35, wide - 0.1, r);
	vec3 c = to_screen(mix(color, theirs, struck));
	float steps = much > 0.78 ? 1.0 : (much > 0.52 ? 0.74 : (much > 0.24 ? 0.5 : 0.26));
	ALBEDO = to_light(mix(c, vec3(1.0), step(0.78, much) * 0.4) * steps);
}
