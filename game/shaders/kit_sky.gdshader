// The sky on the four-kit run (spec v1.56): black at all times (Art Direction:
// nothing ambient), with a little of the ground's cold light at its edge. On
// Roshar, as he remembers it (v1.72), it is day, or a night with stars in it, and
// a storm can be seen coming from the east.
shader_type sky;

uniform vec3 night : source_color = vec3(0.043, 0.043, 0.055);
uniform vec3 low : source_color = vec3(0.1, 0.11, 0.14);
// The land that goes on beyond the map, by day.
uniform vec3 land : source_color = vec3(0.1, 0.11, 0.14);
uniform bool clouds = false;
uniform float stars = 0.0;
uniform vec3 storm : source_color = vec3(0.02, 0.02, 0.03);

global uniform vec4 kit_storm;

float number(vec2 n) {
	return fract(sin(dot(n, vec2(12.9898, 78.233))) * 43758.5453);
}

// Goes round after so many, or there is a line down the sky where it ends.
float round_number(vec2 at, float many) {
	vec2 n = vec2(mod(floor(at.x), many), floor(at.y));
	float after = mod(n.x + 1.0, many);
	vec2 f = fract(at);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(number(n), number(vec2(after, n.y)), f.x), mix(number(n + vec2(0.0, 1.0)), number(vec2(after, n.y + 1.0)), f.x), f.y);
}

float smooth_number(vec2 at) {
	vec2 n = floor(at);
	vec2 f = at - n;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(number(n), number(n + vec2(1.0, 0.0)), f.x), mix(number(n + vec2(0.0, 1.0)), number(n + vec2(1.0)), f.x), f.y);
}

void sky() {
	vec3 c = mix(low, night, smoothstep(0.0, 0.22, abs(EYEDIR.y)));
	if (clouds) {
		// In squares, like everything else, and in few steps.
		vec2 on = floor(vec2(atan(EYEDIR.x, -EYEDIR.z), asin(clamp(EYEDIR.y, -1.0, 1.0))) * 160.0) / 160.0;
		c = mix(low, night, floor(smoothstep(-0.02, 0.55, on.y) * 9.0) / 9.0);
		float high = round_number(vec2(on.x / TAU * 19.0 + TIME * 0.006, on.y * 15.0), 19.0) * 0.6 + round_number(vec2(on.x / TAU * 50.0 + TIME * 0.01, on.y * 34.0), 50.0) * 0.4;
		float cloud = step(0.6, high) * 0.5 + step(0.7, high) * 0.5;
		c = mix(c, low * 1.12, cloud * 0.55 * smoothstep(0.0, 0.1, on.y) * (1.0 - stars));
		c = mix(c, land, floor(smoothstep(0.0, -0.09, on.y) * 5.0) / 5.0);
		if (stars > 0.0) {
			vec2 at = floor(on * 160.0);
			c += vec3(0.7, 0.75, 0.8) * step(1.0 - stars * 0.012, number(at)) * (0.4 + 0.6 * number(at + 5.0)) * smoothstep(0.05, 0.3, on.y);
		}
		// It comes up in the east like a wall.
		float east = sin(on.x);
		float up = kit_storm.w * (0.75 + 0.2 * smooth_number(vec2(on.x * 9.0, TIME * 0.4)));
		float dark = smoothstep(0.06, 0.0, on.y - up * smoothstep(1.0 - 1.7 * kit_storm.w, 1.15 - 0.5 * kit_storm.w, east));
		c = mix(c, storm, max(dark * step(0.01, kit_storm.w), kit_storm.y * 0.8));
	}
	COLOR = c;
}
