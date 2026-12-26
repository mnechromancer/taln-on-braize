// Pixels that belong to the surface (spec v1.56): each face of a stone, and the
// ground, is cut into squares of kit_texel metres, and everything about a square
// is worked out at its middle: where it is, its light, its shadow, its shade. So
// the picture is made of pixels and none of them crawls when the view turns. Far
// off the squares double until one covers a pixel of the screen. KitPlace sets
// these; kit_texel 0 is no pixels at all.

global uniform float kit_texel;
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
	vec2 moves = abs(dFdx(on)) + abs(dFdy(on));
	side = vec2(texel_side(moves.x), texel_side(moves.y));
	texel = floor(on / side);
	return (texel + 0.5) * side - on;
}

// A colour as it shows on the screen, in steps, with the grain in it.
vec3 in_shades(vec3 c, vec2 texel, float pattern) {
	if (kit_texel <= 0.0) {
		return c;
	}
	// Patches in rows, each row pushed along, some of them chipped; and a little of each square's own.
	float row = floor(texel.y / 3.0);
	vec2 patch = vec2(floor((texel.x + 13.0 * texel_number(vec2(row, 5.0))) / 7.0), row);
	float own = texel_number(texel);
	c *= 1.0 + kit_grain * (texel_number(patch + 57.0) - 0.5 + 0.35 * (own - 0.5)) - kit_grain * step(0.985, own);
	float top = max(c.r, max(c.g, c.b));
	float to = floor(top * kit_shades + 0.5 + (pattern - 0.5) * kit_pattern) / kit_shades;
	return c * to / max(top, 0.001);
}
