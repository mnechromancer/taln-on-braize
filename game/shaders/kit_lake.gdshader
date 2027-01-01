// A lake no deeper than a knee (KitLake, spec v1.88), in the ground's squares.
// It shows the ground through itself, and the less there is of it the more. As
// it goes it draws back off the higher ground, in turning lines toward its
// holes, and leaves puddles. Rings: his waves. One surface, so nothing is
// sorted against anything.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 color : source_color = vec3(0.05, 0.2, 0.2);
uniform vec3 light : source_color = vec3(0.6, 0.5, 0.35);
uniform vec3 dark : source_color = vec3(0.02, 0.02, 0.03);
// Dry on this side of it (z), but for the open lake past the huts.
uniform float shore = 0.0;
uniform float level : hint_range(0.0, 1.0) = 1.0;
// How hard it turns round the holes.
uniform float pulls : hint_range(0.0, 1.0) = 0.0;
// x, z, how wide, 1 if it is open.
uniform vec4 holes[4];
// x, z, how far out it is, how strong it still is.
uniform vec4 rings[4];

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How high the ground is there, 0 to 1 of the water's depth.
float bed(vec2 at) {
	float high = 0.16 + 0.52 * kit_noise(at * 0.075) + 0.26 * kit_noise(at * 0.24 + 7.0);
	// The island the huts stand by.
	float near = smoothstep(shore - 2.5, shore + 1.0, at.y + kit_noise(at * 0.4) * 1.6) * (1.0 - smoothstep(11.0, 14.0, at.y + kit_noise(at * 0.3) * 2.0));
	near *= 1.0 - smoothstep(20.0, 26.0, abs(at.x) + kit_noise(at * 0.3) * 3.0);
	high = mix(high, 1.5, near);
	for (int i = 0; i < 4; i++) {
		high -= holes[i].w * 0.5 * (1.0 - smoothstep(2.0, 9.0, distance(at, holes[i].xy)));
	}
	return high;
}

void fragment() {
	vec2 at = world_pos.xz;
	vec2 side = vec2(0.06);
	vec2 texel = floor(at / side);
	if (kit_texel > 0.0) {
		at += to_texel(at, side, texel);
	}
	float slow = floor(TIME * 6.0) / 6.0;
	float hole = 0.0;
	float turn = 0.0;
	for (int i = 0; i < 4; i++) {
		if (holes[i].w <= 0.0) {
			continue;
		}
		vec2 to = at - holes[i].xy;
		float off = length(to);
		float edge = off + kit_noise(at * 1.3) * 0.5;
		hole = max(hole, step(edge, holes[i].z * 0.72));
		// Lines that go round and in.
		float line = fract(atan(to.y, to.x) / 6.2831853 * 3.0 + log(off + 0.6) * 1.1 + slow * (0.35 + 0.9 * pulls));
		turn = max(turn, step(line, 0.13) * pulls * (1.0 - smoothstep(5.0, 15.0, off)) * step(holes[i].z * 0.7, off));
	}
	// Out, it still stands in the lowest places.
	float deep = mix(0.3, 1.06, level) - bed(at) + sin(slow * 0.9 + at.x * 0.3 + at.y * 0.2) * 0.012;
	if (hole < 0.5 && deep < 0.0) {
		discard;
	}
	vec3 c = to_screen(color) * mix(1.15, 0.78, clamp(deep, 0.0, 1.0));
	float swell = kit_noise(vec2(at.x * 0.35 + slow * 0.2, at.y * 0.9 - slow * 0.35)) * 0.6 + kit_noise(vec2(at.x * 0.9 - slow * 0.3, at.y * 2.2)) * 0.4;
	c *= 0.86 + 0.32 * floor(swell * 5.0) / 5.0;
	vec3 shine = to_screen(light);
	float far = clamp((-at.y - 60.0) / 120.0, 0.0, 1.0);
	c = mix(c, shine, step(0.79, swell) * (0.35 + 0.3 * far));
	float foam = step(deep, 0.022) * step(hole, 0.5);
	foam = max(foam, turn * 0.8);
	float bright = 0.0;
	for (int i = 0; i < 4; i++) {
		if (rings[i].w <= 0.0) {
			continue;
		}
		float off = distance(at, rings[i].xy) + kit_noise(at * 0.8) * 0.5;
		foam = max(foam, step(abs(off - rings[i].z), 0.28 + 0.5 * rings[i].w));
		bright = max(bright, step(rings[i].z - 2.4, off) * step(off, rings[i].z) * rings[i].w);
	}
	c *= 1.0 + 0.35 * bright;
	c = mix(c, shine * 1.08, foam * 0.85);
	c = mix(c, to_screen(dark) * 0.7, hole * (1.0 - 0.9 * turn));
	c *= kit_daylight(world_pos);
	ALBEDO = to_light(c);
	ROUGHNESS = 1.0;
	// Past the map it hides what is under it.
	float open = max(smoothstep(12.0, 20.0, at.y), smoothstep(42.0, 52.0, abs(at.x)));
	ALPHA = max(max(mix(0.42, 0.72, clamp(deep * 1.6, 0.0, 1.0)), foam * 0.95), max(hole, open));
}
