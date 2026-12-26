// Pixels that belong to the surface (spec v1.56): each face of a stone, and the
// ground, is cut into squares of kit_texel metres, and everything about a square
// is worked out at its middle: where it is, its light, its shadow, its shade. So
// the picture is made of pixels and none of them crawls when the view turns. Far
// off the squares double until one covers a line of the picture at its 720. KitPlace sets
// these; kit_texel 0 is no pixels at all.

global uniform float kit_texel;
// How many lines the picture has for each one it was meant to have, 1 or more:
// a square covers as much of a big window as of a small one.
global uniform float kit_finer;
// Steps from black to white, how far the pattern pushes a pixel over a step, and
// how much one square differs from the next.
global uniform float kit_shades;
global uniform float kit_pattern;
global uniform float kit_grain;

float texel_number(vec2 i) {
	return fract(sin(dot(mod(i, 1024.0), vec2(12.9898, 78.233))) * 43758.5453);
}

float texel_side(float moves) {
	return kit_texel * exp2(ceil(max(log2(max(moves, 0.00001) / kit_texel), 0.0)));
}

// From here on a surface to the middle of its square. on: metres along two ways
// of the surface. side: how big the square is. texel: which one.
vec2 to_texel(vec2 on, out vec2 side, out vec2 texel) {
	vec2 moves = (abs(dFdx(on)) + abs(dFdy(on))) * max(kit_finer, 1.0);
	side = vec2(texel_side(moves.x), texel_side(moves.y));
	texel = floor(on / side);
	return (texel + 0.5) * side - on;
}

// Squares go together in chips, as somebody would draw them: rows of stones with
// uneven edges. x: the chip's own number, 0 to 1. y: 1 on its upper edge, -1 on
// its lower, 0 between.
vec2 chip(vec2 texel) {
	float push = floor(texel_number(vec2(floor(texel.x / 5.0), 3.0)) * 3.0);
	float high = 5.0;
	float row = floor((texel.y + push) / high);
	float in_row = texel.y + push - row * high;
	float wide = 8.0 + floor(5.0 * texel_number(vec2(row, 11.0)));
	float along = texel.x + floor(40.0 * texel_number(vec2(row, 5.0)));
	float which = floor(along / wide);
	// Now and then two stones in a row are one.
	which -= step(0.6, texel_number(vec2(which, row + 31.0))) * mod(which, 2.0);
	return vec2(texel_number(vec2(which, row) + 57.0), in_row > high - 1.5 ? 1.0 : (in_row < 0.5 ? -1.0 : 0.0));
}

// A colour as it shows on the screen, in steps. A step's edge goes round whole
// chips, and a few chips have a lit edge and a dark one.
vec3 in_shades(vec3 c, vec2 texel, vec2 of) {
	if (kit_texel <= 0.0) {
		return c;
	}
	c *= 1.0 + kit_grain * (of.x - 0.5) + kit_grain * step(0.8, of.x) * (of.y > 0.0 ? 0.9 : 1.3 * of.y);
	float top = max(c.r, max(c.g, c.b));
	float to = floor(top * kit_shades + 0.5 + (fract(of.x * 7.0) - 0.5) * kit_pattern) / kit_shades;
	return c * to / max(top, 0.001);
}
