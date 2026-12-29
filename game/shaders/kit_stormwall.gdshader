// The front of a storm on Roshar, as he remembers it (KitStorm, spec v1.72): dust
// and stones as high as a hill, in squares, thick at the foot and torn at the top.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 dust : source_color = vec3(0.14, 0.1, 0.07);
uniform vec3 dark : source_color = vec3(0.02, 0.02, 0.03);
uniform float thick = 1.0;

varying vec3 at;

float number(vec2 n) {
	return fract(sin(dot(n, vec2(12.9898, 78.233))) * 43758.5453);
}

float smooth_number(vec2 p) {
	vec2 n = floor(p);
	vec2 f = p - n;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(number(n), number(n + vec2(1.0, 0.0)), f.x), mix(number(n + vec2(0.0, 1.0)), number(n + vec2(1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Dust that rolls over itself: slow big shapes with small ones torn off them.
float rolling(vec2 p, float t) {
	float a = smooth_number(p * vec2(0.055, 0.075) + vec2(t * 0.35, -t * 0.55));
	float b = smooth_number(p * vec2(0.14, 0.17) + vec2(-t * 0.5, -t * 1.2) + a * 2.0);
	float c = smooth_number(p * vec2(0.42, 0.46) + vec2(t * 0.8, -t * 2.3) + b * 1.5);
	return a * 0.5 + b * 0.32 + c * 0.18;
}

void fragment() {
	vec2 on = (floor(at.zy / 0.3) + 0.5) * 0.3;
	float t = floor(TIME * 12.0) / 12.0;
	float roll = rolling(on, t);
	float high = clamp(on.y / 45.0, 0.0, 1.0);
	float there = thick * 1.05 - high * high * 0.95 + (roll - 0.5) * 1.1;
	if (there < 0.4) {
		discard;
	}
	// Lit from over it, so what bulges out is lighter on its upper side.
	float bulge = roll - rolling(on + vec2(0.0, 1.8), t);
	float shade = clamp(0.42 + bulge * 3.4 + (roll - 0.5) * 0.9 - high * 0.25, 0.0, 1.0);
	shade = floor(shade * 7.0) / 7.0;
	vec3 c = mix(dark, mix(dust * 1.7, dark * 3.0, smoothstep(0.15, 0.7, high)), shade);
	// Where it scrapes along the ground, and the stones it carries.
	c = mix(c, dust * 2.1, smoothstep(0.08, 0.0, high) * (0.35 + 0.5 * smooth_number(on * vec2(0.8, 0.5) + vec2(t * 5.0, 0.0))));
	vec2 stones = vec2(at.z * 0.55 + t * 5.0, at.y * 0.55 - t * 2.0 + sin(at.z * 0.2 + t) * 0.8);
	c = mix(c, dark, step(0.985, number(floor(stones))) * step(distance(fract(stones), vec2(0.5)), 0.42) * step(high, 0.4));
	// Light somewhere in it, now and then.
	float when = floor(TIME * 1.3);
	float flash = step(0.62, number(vec2(when, 3.0))) * smoothstep(1.0, 0.0, fract(TIME * 1.3) * 2.2);
	c += dark * 14.0 * flash * smoothstep(34.0, 0.0, distance(on, vec2((number(vec2(when, 7.0)) - 0.5) * 200.0 - 80.0, 24.0))) * roll;
	ALBEDO = c;
	ALPHA = clamp((there - 0.36) * 4.0, 0.0, 0.98) * smoothstep(0.5, 3.5, length(VERTEX));
}
