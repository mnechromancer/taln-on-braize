// The net of cracks the four-kit run's light comes through (spec v1.56): seen
// from above by kit_stone, from below by kit_ice. Needs kit_place.gdshaderinc.

uniform float crack_cell = 7.5;
uniform float crack_least = 0.03;
uniform float crack_most = 0.15;

vec2 crack_hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Metres to the nearest crack (after Inigo Quilez's edge distance), and a number for the slab.
vec2 crack_at(vec2 at) {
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
