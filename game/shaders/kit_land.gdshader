// What stands far behind a map of Braize (KitLandmark, P2-96): stone in the
// place's own colours, lit from its foot by what comes out of the ground and by
// the lights in itself. The black fog would take all of it from where he stands,
// so it has an air of its own: it goes darker with how far it is, never away.
// COLOR_0's red is a stone's own shade, its blue how much of its light falls there.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 stone : source_color = vec3(0.35, 0.34, 0.31);
uniform vec3 edge : source_color = vec3(0.65, 0.62, 0.56);
uniform vec3 seep : source_color = vec3(0.44, 0.45, 0.53);
// This one's own light, 0 to 1, and whether this is the light itself.
uniform float lit = 1.0;
uniform bool is_light = false;
// How high the light from the ground goes, and what is left of everything that far off.
uniform float foot = 16.0;
uniform float air = 0.6;
// How bright its own light is, and how much of it falls on its stone.
uniform float shines = 1.0;
uniform float falls = 0.6;
// Goes from 0 to 1 with it: the last it does is flare.
uniform float flare = 0.0;

varying vec3 world_pos;
varying vec3 own_pos;
varying vec2 tone;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own_pos = VERTEX * length(MODEL_MATRIX[0].xyz);
	tone = vec2(COLOR.r, COLOR.b);
}

void fragment() {
	vec3 facing = normalize((INV_VIEW_MATRIX * vec4(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), 0.0)).xyz);
	vec3 view = normalize(CAMERA_POSITION_WORLD - world_pos);
	if (dot(facing, view) < 0.0) {
		facing = -facing;
	}
	vec2 side = vec2(0.0);
	vec2 texel = vec2(0.0);
	vec3 out_of = normalize(cross(dFdy(own_pos), dFdx(own_pos)));
	if (kit_texel > 0.0) {
		vec3 across = abs(out_of.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), out_of));
		vec3 along = cross(out_of, across);
		// Its squares are bigger than the map's: a chip of it is a block.
		to_texel(vec2(dot(own_pos, across), dot(own_pos, along)) * 0.5, side, texel);
	}
	vec3 glow = to_screen(seep);
	vec3 c;
	if (is_light) {
		float beat = 0.86 + 0.14 * sin(TIME * 0.9 + own_pos.x * 0.21 + own_pos.y * 0.13);
		c = mix(to_screen(stone) * 0.12, glow * (1.35 * shines + flare) * beat, clamp(lit + flare, 0.0, 1.0));
		ALBEDO = to_light(c * mix(air, 1.0, 0.45));
	} else {
		float low = exp(-max(world_pos.y, 0.0) / foot);
		float rim = pow(1.0 - clamp(dot(facing, view), 0.0, 1.0), 2.4);
		c = to_screen(stone) * tone.x * (0.27 + 0.08 * facing.x + 0.1 * max(facing.y, 0.0) + 0.05 * facing.z);
		c += glow * low * (0.34 + 0.2 * max(-facing.y, 0.0));
		c += to_screen(edge) * rim * 0.1;
		c += glow * tone.y * falls * (lit + flare * 1.5);
		ALBEDO = to_light(in_shades(c * air, texel, chip(texel)));
	}
}
