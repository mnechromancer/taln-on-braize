// A lane on the ground that something of theirs is about to run down (P2-85), in
// the ground's own squares like a sign of theirs (kit_ring): dark inside, teeth
// along its sides, arrows that go the way it will. The card covers it and a bit more.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(0.0);
// Where it begins and which way it goes (x, z), how long it is and half as wide.
uniform vec2 from;
uniform vec2 way = vec2(0.0, 1.0);
uniform float along = 1.0;
uniform float half_wide = 1.0;
// How much of the warning is over: it fills that far.
uniform float share : hint_range(0.0, 1.0) = 0.0;
uniform float thick = 0.32;
// Metres from one arrow to the next, and how fast they go.
uniform float every = 4.5;
uniform float pace = 7.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	vec2 off = at - from;
	float u = dot(off, way);
	float v = abs(dot(off, vec2(-way.y, way.x)));
	if (u < 0.0 || u > along || v > half_wide) {
		discard;
	}
	float line = max(thick, square);
	// Teeth along both sides, pointing in.
	float tooth = abs(fract(u / 1.6) * 2.0 - 1.0) * 0.55;
	bool on = v > half_wide - line - tooth || u > along - line * 1.5;
	// Arrows, brighter where the warning has come to.
	float bent = u + v * 0.8;
	float arrow = fract((bent - TIME * pace) / every);
	bool points = arrow < max(0.16, square / every) && v < half_wide - 1.0 && u < along - 1.0;
	bool full = u <= share * along;
	if (on) {
		ALBEDO = color.rgb;
		ALPHA = color.a;
	} else if (points) {
		ALBEDO = color.rgb;
		ALPHA = color.a * (full ? 0.75 : 0.35);
	} else {
		ALBEDO = mix(dark.rgb, color.rgb, full ? 0.22 : 0.0);
		ALPHA = dark.a * (full ? 0.75 : 0.5);
	}
}
