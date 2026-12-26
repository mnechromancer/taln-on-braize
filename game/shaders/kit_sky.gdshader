// The sky on the four-kit run (spec v1.56): black, a few stars, and a little of
// the cold light at the edge of the ground.
shader_type sky;

uniform vec3 night : source_color = vec3(0.043, 0.043, 0.055);
uniform vec3 low : source_color = vec3(0.1, 0.11, 0.14);
uniform float stars = 0.7;

float number(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec3 c = mix(low, night, smoothstep(0.0, 0.22, abs(EYEDIR.y)));
	if (EYEDIR.y > 0.03) {
		// A net over the sky with at most one star in a square.
		vec2 on = vec2(atan(EYEDIR.x, EYEDIR.z) * 26.0, EYEDIR.y * 34.0);
		vec2 square = floor(on);
		float n = number(square);
		vec2 at = vec2(number(square + 7.0), number(square + 19.0)) * 0.7 + 0.15;
		float off = length((fract(on) - at) * vec2(sqrt(1.0 - EYEDIR.y * EYEDIR.y), 1.0));
		c += vec3(0.8, 0.85, 1.0) * stars * step(0.86, n) * (1.0 - smoothstep(0.02, 0.05, off)) * (0.3 + 0.7 * number(square + 3.0));
	}
	COLOR = c;
}
