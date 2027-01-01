// The net of cracks the four-kit run's light comes through (spec v1.56): seen
// from above by kit_stone, from below by kit_ice. Needs kit_place.gdshaderinc.

uniform float crack_cell = 7.5;
uniform float crack_least = 0.03;
uniform float crack_most = 0.15;
// How the slabs lie (KitLand, P2-96): 0 any shape, 1 in rows, 2 in rings round
// crack_middle, 3 any shape and one wide seam from end to end. Rows and rings:
// how many times as long as wide a slab is, how far each is moved against the
// next, and whether rows go from side to side.
uniform int crack_kind = 0;
uniform float crack_long = 1.0;
uniform float crack_shift = 0.5;
uniform bool crack_across = false;
uniform vec2 crack_middle = vec2(0.0);
uniform float crack_split = 0.0;

vec2 crack_hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float crack_near(float share) {
	return min(share, 1.0 - share);
}

vec2 crack_rows(vec2 at) {
	at = crack_across ? at.yx : at;
	// Nobody laid them, so none is quite straight.
	at += vec2(sin(at.y * 0.17 + 1.3) + 0.5 * sin(at.y * 0.41), sin(at.x * 0.23)) * 0.045 * crack_cell;
	float row = floor(at.x / crack_cell);
	float long = crack_cell * crack_long;
	float along = at.y / long + crack_shift * crack_hash2(vec2(row, 3.0)).x * 7.0;
	float away = min(crack_near(fract(at.x / crack_cell)) * crack_cell, crack_near(fract(along)) * long);
	return vec2(away, crack_hash2(vec2(row, floor(along)) + 17.0).x);
}

vec2 crack_rings(vec2 at) {
	at -= crack_middle;
	float r = length(at) + 0.05 * crack_cell * sin(atan(at.y, at.x) * 7.0 + 1.0);
	float ring = floor(r / crack_cell);
	// Always so many times nine.
	float many = 9.0 * max(1.0, floor(TAU * (ring + 0.5) / (9.0 * crack_long) + 0.5));
	float along = (atan(at.y, at.x) / TAU + crack_shift * crack_hash2(vec2(ring, 5.0)).x) * many;
	float away = min(crack_near(fract(r / crack_cell)) * crack_cell, crack_near(fract(along)) / many * TAU * r);
	return vec2(away, crack_hash2(vec2(ring, mod(floor(along), many)) + 17.0).x);
}

// Metres to the nearest crack (after Inigo Quilez's edge distance), and a number for the slab.
vec2 crack_net(vec2 at) {
	vec2 x = at / crack_cell;
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + crack_hash2(n + g) - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
			}
		}
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 r = mg + vec2(float(i), float(j)) + crack_hash2(n + mg + vec2(float(i), float(j))) - f;
			if (dot(mr - r, mr - r) > 0.00001) {
				md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return vec2(md * crack_cell, crack_hash2(n + mg + 17.0).x);
}

// Metres to the edge of the one wide seam, less than 0 inside it.
float crack_seam(vec2 at) {
	float bend = 1.6 * sin(at.y * 0.071) + 0.7 * sin(at.y * 0.19 + 2.0) + 0.25 * sin(at.y * 0.67) + 0.12 * sin(at.y * 1.9);
	float wide = crack_split * (0.3 + 0.7 * abs(sin(at.y * 0.053 + 0.6))) * (1.0 + 0.22 * sin(at.y * 1.3) * sin(at.y * 0.47));
	return abs(at.x - crack_middle.x - bend) - wide;
}

// How deep in it that is, 0 outside to 1 in its middle.
float crack_deep(vec2 at) {
	return crack_kind == 3 && crack_split > 0.0 ? clamp(-crack_seam(at) / crack_split, 0.0, 1.0) : 0.0;
}

vec2 crack_at(vec2 at) {
	if (crack_kind == 1) {
		return crack_rows(at);
	}
	if (crack_kind == 2) {
		return crack_rings(at);
	}
	vec2 crack = crack_net(at);
	if (crack_kind == 3) {
		crack.x = min(crack.x, abs(crack_seam(at)));
	}
	return crack;
}

#ifndef IN_FOG
// The crack itself, 0 to 1, thinner far off than it is wide so it never
// flickers. side: how big a square of the surface is, 0 without squares.
float crack_line(float away, float open, vec2 at, vec2 side) {
	float wide = mix(crack_least, crack_most, open);
	if (side.x > 0.0) {
		float square = max(side.x, side.y);
		return step(away, max(wide, square) * 0.5) * clamp(wide / square, 0.3, 1.0);
	}
	float far = fwidth(at.x) + fwidth(at.y);
	return (1.0 - smoothstep(wide * 0.5, wide + far * 0.7, away)) / (1.0 + far * 5.0);
}
#endif
