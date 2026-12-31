// A piece of somebody who fell apart (P2-167, spec v2.78): the picture that was
// shown of him last (kit_card), but only the part of it that belongs to this
// piece. Where the piece is by now is worked out here, from when he fell and
// which way he went. Turned in whole texels, so it stays a pixel picture.
shader_type spatial;
render_mode specular_disabled, cull_disabled, skip_vertex_transform;

#define OWN_LIGHT
#include "res://shaders/braize_light.gdshaderinc"
#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"
#include "res://shaders/kit_card.gdshaderinc"

uniform sampler2DArray pictures : filter_nearest, repeat_disable;
uniform sampler2D inks : filter_nearest, repeat_disable;
uniform float grain = 0.03;
uniform float now = 0.0;
// See KitPiecesTuning.
uniform float seconds = 1.0;
uniform float goes = 0.3;
uniform float gravity = 24.0;
uniform float apart = 2.0;
uniform float up = 3.0;
uniform float bounces = 0.3;
uniform float spins = 1.0;
uniform float light_lasts = 0.5;
uniform float flash = 0.05;

const vec2 GRID = vec2(2.0, 3.0);
const int PLAIN = 0;

varying vec2 on;
varying flat vec3 cell;
varying flat vec2 size;
varying flat vec2 middle;
varying flat vec2 turned;
varying flat vec3 place;
varying flat vec3 right;
varying flat vec3 upward;
varying flat vec3 toward;
varying flat float big;
varying flat float age;
varying flat float number;
varying flat float who;

float dice(float a, float b) {
	return fract(sin(dot(vec2(a, b), vec2(12.9898, 78.233))) * 43758.5453);
}

// The middle of a piece in the picture, in texels.
vec2 middle_of(vec2 at, float seed) {
	float n = at.x + at.y * GRID.x;
	vec2 off = vec2(dice(n + 1.0, seed), dice(n + 31.0, seed)) - 0.5;
	return (at + 0.5 + off * 0.7) / GRID * size;
}

void vertex() {
	vec4 told = floor(COLOR + 0.5);
	cell = vec3(mod(told.r, 256.0), floor(told.r / 256.0), mod(told.b, 4096.0));
	size = vec2(mod(told.g, 256.0), floor(told.g / 256.0));
	vec2 from = vec2(mod(told.a, 256.0), floor(told.a / 256.0)) - 128.0;
	big = grain * MODEL_MATRIX[1].x * exp2(floor(told.b / 4096.0));
	age = now - INSTANCE_CUSTOM.x;
	number = INSTANCE_CUSTOM.y;
	who = INSTANCE_CUSTOM.z;
	right = INV_VIEW_MATRIX[0].xyz;
	upward = INV_VIEW_MATRIX[1].xyz;
	toward = INV_VIEW_MATRIX[2].xyz;
	vec2 at = vec2(mod(number, GRID.x), floor(number / GRID.x));
	middle = middle_of(at, who);
	vec2 share = middle / max(size, vec2(1.0));
	vec3 begins = MODEL_MATRIX[3].xyz + (right * (from.x + middle.x) + upward * (from.y + middle.y)) * big;
	vec3 goes_off = MODEL_MATRIX[0].xyz * (0.6 + 0.8 * dice(number, who + 3.0))
			+ (right * (share.x - 0.5) * 2.0 + toward * (dice(number, who + 7.0) - 0.5)) * apart
			+ vec3(0.0, up * (0.3 + 0.9 * share.y) * (0.6 + 0.8 * dice(number, who + 11.0)), 0.0);
	// Up, down, up once more and down again: how high it is by now over where it lies in the end.
	float low = MODEL_MATRIX[3].y + MODEL_MATRIX[1].y + 0.35 * size.y / GRID.y * big;
	float high = max(begins.y - low, 0.0);
	float falls = (goes_off.y + sqrt(goes_off.y * goes_off.y + 2.0 * gravity * high)) / gravity;
	float again = (gravity * falls - goes_off.y) * bounces;
	float lies = falls + 2.0 * again / gravity;
	float t = max(age, 0.0);
	float late = clamp(t - falls, 0.0, lies - falls);
	float y = t < falls ? high + goes_off.y * t - 0.5 * gravity * t * t : max(again * late - 0.5 * gravity * late * late, 0.0);
	float far = min(t, falls) + late * 0.45;
	place = vec3(begins.x + goes_off.x * far, low + y, begins.z + goes_off.z * far);
	// It spins until it lies, in sixteenths of a turn.
	float angle = floor((dice(number, who + 17.0) - 0.5) * 2.0 * spins * min(t, lies) * 16.0 + 0.5) / 16.0 * TAU;
	turned = vec2(cos(angle), sin(angle));
	vec2 wide = size / GRID * 0.95 + 1.5;
	float reach = ceil(length(wide));
	bool is_there = age >= 0.0 && age < seconds && size.x > 0.5;
	on = VERTEX.xy * 2.0 * reach;
	VERTEX = is_there ? (VIEW_MATRIX * vec4(place + (right * on.x + upward * on.y) * big, 1.0)).xyz : vec3(0.0, 0.0, 1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// The texel's four numbers, if it is there and belongs to this piece.
vec4 look(vec2 p) {
	ivec2 t = ivec2(floor(middle + vec2(turned.x * p.x + turned.y * p.y, turned.x * p.y - turned.y * p.x)));
	if (t.x < 0 || t.y < 0 || t.x >= int(size.x) || t.y >= int(size.y)) {
		return vec4(0.0);
	}
	vec2 of = vec2(t) + 0.5;
	float mine = distance(of, middle);
	vec2 at = floor(of / size * GRID);
	for (float y = -1.0; y < 1.5; y++) {
		for (float x = -1.0; x < 1.5; x++) {
			vec2 other = at + vec2(x, y);
			if (other.x > -0.5 && other.y > -0.5 && other.x < GRID.x - 0.5 && other.y < GRID.y - 0.5
					&& distance(of, middle_of(other, who)) < mine - 0.001) {
				return vec4(0.0);
			}
		}
	}
	return floor(texelFetch(pictures, ivec3(ivec2(cell.xy) + t, int(cell.z)), 0) * 255.0 + 0.5);
}

void fragment() {
	vec2 p = floor(on) + 0.5;
	vec4 here = look(p);
	vec4 near[4] = vec4[](look(p + vec2(0.0, 1.0)), look(p - vec2(0.0, 1.0)), look(p + vec2(1.0, 0.0)), look(p - vec2(1.0, 0.0)));
	float ahead = 0.0;
	float bare = 0.0;
	float whose = 0.0;
	for (int i = 0; i < 4; i++) {
		if (near[i].r > 0.5) {
			ahead = max(ahead, near[i].a);
			whose = near[i].r;
		} else {
			bare += 0.25;
		}
	}
	bool is_line = here.r < 0.5;
	if ((is_line && ahead < 0.5) || texel_number(p + number * 7.0) > (seconds - age) / goes) {
		discard;
	}
	float forward = (is_line ? ahead - 1.0 : here.a) - 128.0;
	vec3 at = place + (right * p.x + upward * p.y) * big + toward * forward * grain * MODEL_MATRIX[1].x;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	DEPTH = clip.z / clip.w;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// The outline pass knows a card by this and leaves it its own line.
	ROUGHNESS = 0.0;
	vec2 leans = (here.gb - 128.0) / 127.0;
	vec3 facing_card = vec3(leans, sqrt(max(1.0 - dot(leans, leans), 0.0)));
	facing_card.xy = vec2(turned.x * leans.x - turned.y * leans.y, turned.y * leans.x + turned.x * leans.y);
	NORMAL = is_line ? vec3(0.0, 0.0, 1.0) : facing_card;
	ALBEDO = vec3(0.0);
	// Its light goes out, and the light round it.
	float lasts = clamp(1.0 - age / max(light_lasts, 0.001), 0.0, 1.0);
	if (is_line) {
		EMISSION = mix(card_line, card_line_of(whose), lasts);
	} else {
		vec4 made = texelFetch(inks, ivec2(int(here.r), 0), 0);
		vec3 c = made.rgb;
		bool is_plain = int(made.a * 5.0 + 0.5) == PLAIN;
		float left = is_plain ? 0.0 : lasts;
		vec3 dull = is_plain ? c : mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))) * 0.45, c, left);
		vec3 facing = normalize(right * facing_card.x + upward * facing_card.y + toward * facing_card.z);
		vec3 shown = mix(card_steps(card_shown(dull, at, facing, bare, CAMERA_POSITION_WORLD.y < 0.0)), c * 1.05, left);
		shown = mix(shown, vec3(1.0, 0.95, 0.88), step(age, flash));
		EMISSION = to_light(shown);
		ALBEDO = to_light(dull) * (1.0 - left) * mix(1.0, 0.8 * kit_daylight(at), kit_day);
	}
}

// Lamps, in the stone's steps, as on a card.
void light() {
	float i = clamp(0.15 + 0.85 * dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (braize_light_steps > 0) {
		float steps = float(braize_light_steps) * 2.0;
		i = clamp(floor(i * steps + 0.5) / steps, 0.0, 1.0);
	}
	DIFFUSE_LIGHT += i * LIGHT_COLOR / PI;
}
