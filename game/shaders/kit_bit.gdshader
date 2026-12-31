// A bit of something in the air on the four-kit run (P2-48): a chip of stone, a
// spark, a ball of light, a wisp. It is drawn as the figures are: on a card, in
// squares as big as the ground's, in a few flat shades, with a dark line round
// it. His light is brightest in the middle; theirs is dark there and burns at the rim.
shader_type spatial;
render_mode specular_disabled, cull_disabled, skip_vertex_transform, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

const int CHIP = 0;
const int SPARK = 1;
const int ORB = 2;
const int WISP = 3;
const int ROCK = 4;
const int STAR = 5;
const int HIT = 6;

uniform int kind = 1;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform vec3 line : source_color = vec3(0.043, 0.043, 0.055);
// Its number, where nothing else tells one from the next.
uniform float number = 0.0;
// 0 whole, 1 gone, where no particle says it.
uniform float gone = 0.0;
// Metres it is drawn nearer the eye than it is: an eye before the brow over it.
uniform float pull = 0.0;
// As wide as this for each metre it is off (at 60 degrees), and it isn't drawn. Never an eye.
uniform float in_the_eye = 0.6;

varying vec2 on;
varying flat float wide;
varying flat float own;
varying flat float age;

void vertex() {
	wide = length(MODEL_MATRIX[0].xyz);
	own = fract(number * 0.317 + float(INSTANCE_ID) * 0.61803 + 0.137);
	age = max(gone, INSTANCE_CUSTOM.y);
	on = (UV - 0.5) * vec2(wide, -wide);
	vec3 at = MODEL_MATRIX[3].xyz;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(on, 0.0);
	// Along the line of sight, so it stays as big and where it was.
	VERTEX *= 1.0 - min(pull / max(length(VERTEX), 0.1), 0.5);
	// One that would fill half of the picture flies into the eye: it is left out.
	float off = length((VIEW_MATRIX * vec4(at, 1.0)).xyz) * 1.732 / abs(PROJECTION_MATRIX[1][1]);
	if ((pull <= 0.0 || kind == HIT) && wide > off * in_the_eye) {
		VERTEX = vec3(0.0, 0.0, 1.0);
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float pick(float n) {
	return texel_number(vec2(floor(own * 911.0) + n * 7.0, n * 3.0 + 1.0));
}

// How far out of the shape p is, below 0 inside, and which of its sides is the
// nearest: a stone is what is left between six cuts.
vec2 cut(vec2 p) {
	float out_by = -9.0;
	float side = 0.0;
	for (int i = 0; i < 6; i++) {
		// It tumbles, a few turns of the picture a second.
		float a = (float(i) + 0.7 * pick(float(i))) * 1.0472 + floor(TIME * 12.0 + own * 5.0) * (own - 0.5) * 0.9;
		float d = dot(p, vec2(cos(a), sin(a))) - (0.55 + 0.4 * pick(float(i) + 9.0));
		if (d > out_by) {
			out_by = d;
			side = a;
		}
	}
	return vec2(out_by, side);
}

bool is_in(vec2 p, vec2 texel) {
	if (kind == CHIP || kind == ROCK) {
		return cut(p).x < 0.0;
	}
	if (kind == SPARK) {
		return abs(p.x) + abs(p.y) < 1.0 - 0.5 * age;
	}
	float r = length(p);
	if (kind == STAR) {
		// Four long rays and four short ones that lick about.
		float a = atan(p.y, p.x) + 0.2 * sin(floor(TIME * 8.0) * 1.7);
		float licks = 0.1 * (texel_number(vec2(floor(a * 4.0) + 40.0, floor(TIME * 8.0))) - 0.5);
		return r < 0.5 + licks + 0.5 * pow(abs(cos(a * 2.0)), 5.0) + 0.16 * pow(abs(sin(a * 2.0)), 3.0);
	}
	if (kind == HIT) {
		// Where something of his strikes: two long rays, two shorter ones, turned as it likes.
		float a = atan(p.y, p.x) + own * 3.1416;
		float long_by = pow(abs(cos(a)), 26.0);
		float short_by = 0.62 * pow(abs(sin(a)), 26.0);
		float between = 0.42 * pow(abs(sin(a * 2.0)), 9.0);
		return r < (1.0 - age) * 0.2 + (1.0 - 0.45 * age) * max(max(long_by, short_by), between * (1.0 - age));
	}
	if (kind == WISP) {
		return r < 1.0 && texel_number(texel + floor(own * 97.0)) > age * 1.15 + 0.35 * r * r;
	}
	return r < 1.0;
}

void fragment() {
	vec2 side = vec2(0.02);
	vec2 texel = floor(on / side);
	vec2 at = on + (texel + 0.5) * side - on;
	if (kit_texel > 0.0) {
		at = on + to_texel(on, side, texel);
	}
	vec2 half_of = vec2(max(wide * 0.5, side.x));
	vec2 p = at / half_of;
	vec2 step_by = side / half_of;
	bool here = is_in(p, texel);
	// So small that no square's middle is in it: one square.
	if (!here && half_of.x <= side.x * 1.01) {
		here = max(abs(p.x), abs(p.y)) < 0.9;
	}
	if (!here) {
		discard;
	}
	bool edge = !is_in(p + vec2(step_by.x, 0.0), texel + vec2(1.0, 0.0)) || !is_in(p - vec2(step_by.x, 0.0), texel - vec2(1.0, 0.0))
			|| !is_in(p + vec2(0.0, step_by.y), texel + vec2(0.0, 1.0)) || !is_in(p - vec2(0.0, step_by.y), texel - vec2(0.0, 1.0));
	vec3 c = to_screen(color);
	vec3 inner = to_screen(core);
	vec3 shown = c;
	// A few squares across: no room for a line.
	bool roomy = half_of.x > side.x * 2.6;
	if (kind == CHIP || kind == ROCK) {
		vec2 near = cut(p);
		// Lit from over the left shoulder, as the figures are; flat on top.
		float turned = near.x > -0.42 ? 0.5 + 0.5 * cos(near.y - 2.2) : 0.72;
		shown = c * (0.42 + floor(turned * 4.0 + 0.5) * 0.17);
		if (kind == ROCK) {
			// It burns inside: the splits show it.
			float split = abs(sin(p.x * (3.0 + 2.0 * own) + p.y * 2.4 + own * 9.0) * 0.6 + 0.35 * sin(p.y * 5.0 - p.x * 2.0));
			if (split < max(0.14, step_by.x * 0.45)) {
				shown = inner;
			}
		}
		if (edge && roomy) {
			shown = kind == ROCK ? mix(to_screen(line), inner, 0.35) : to_screen(line);
		}
	} else if (kind == SPARK) {
		shown = roomy && abs(p.x) + abs(p.y) < 0.5 - 0.3 * age ? inner : c;
	} else if (kind == HIT) {
		float r = length(p);
		shown = r < 0.36 - 0.3 * age ? inner : c;
	} else if (kind == STAR) {
		float r = length(p);
		float wobble = 0.08 * sin(floor(TIME * 8.0) * 2.3);
		shown = r < 0.26 + wobble ? inner : (r < 0.42 + wobble ? mix(inner, c, 0.55) : (r < 0.6 ? c : c * 0.7));
	} else {
		float r = length(p - vec2(-0.12, 0.14));
		float wobble = 0.18 * (texel_number(floor(texel / 2.0) + floor(TIME * 9.0 + own * 31.0)) - 0.5);
		float ring = r + wobble;
		shown = ring < 0.42 ? inner : (ring < 0.78 ? mix(inner, c, 0.62) : c);
		if (kind == WISP) {
			shown *= 1.0 - 0.35 * age;
		}
	}
	ALBEDO = vec3(0.0);
	EMISSION = to_light(shown);
	// The outline pass leaves it its own line.
	ROUGHNESS = 0.0;
}
