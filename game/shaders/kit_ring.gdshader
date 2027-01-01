// A ring on the ground, a sign or somebody's reach, in the ground's own squares
// (spec v1.56). The mesh is a ring a little wider than the one that shows.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
// Where it begins, of its outer edge.
uniform float inner = 0.9;
// 1 as it is drawn, 0 gone: it goes square by square.
uniform float left = 1.0;
// Theirs (P2-48): teeth that point in, and the ground dark inside it.
uniform float teeth = 0.0;
// Metres it is wide at most, 0 as wide as inner says.
uniform float thick = 0.0;
uniform vec4 dark : source_color = vec4(0.0);
// Ground that gives way (P2-97): how far its cracks have come from the middle,
// 0 to 1, and from 1 on it is open. Below 0 it is no such thing. Open it is a
// hole with a broken edge, nothing regular (P2-109): teeth are theirs.
uniform float broken = -1.0;
const float CRACKS = 7.0;
const float SHARDS = 9.0;

float shard(float number, vec3 at) {
	return texel_number(vec2(mod(number, SHARDS) * 13.0 + 5.0, floor(at.x * 2.0) + floor(at.z * 3.0)));
}

varying vec3 world_pos;
varying flat vec3 middle;
varying flat vec2 wide;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
	wide = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 at = world_pos.xz;
	float square = 0.0;
	if (kit_texel > 0.0) {
		vec2 side;
		vec2 texel;
		at += to_texel(at, side, texel);
		square = max(side.x, side.y);
	}
	vec2 off = at - middle.xz;
	float r = length(off / wide);
	// Never thinner than a square, or far off it comes and goes.
	float least = max(min(wide.x, wide.y), 0.01);
	float from = min(thick > 0.0 ? max(inner, 1.0 - thick / least) : inner, 1.0 - square / least);
	if (broken >= 1.0) {
		// Straight from one corner of what broke off to the next.
		float turn = (atan(off.y, off.x) / 6.28318 + 0.5) * SHARDS;
		float edge = mix(shard(floor(turn), middle), shard(floor(turn) + 1.0, middle), fract(turn));
		float out_to = 1.0 - 0.3 * edge;
		if (r > out_to) {
			discard;
		}
		from = min(out_to - square * 1.5 / least, out_to - 0.06 / least);
	} else if (teeth > 0.0) {
		float round_it = floor(least * 4.5) + 7.0;
		float tooth = abs(fract(atan(off.y, off.x) / 6.28318 * round_it) * 2.0 - 1.0);
		from -= teeth * tooth / max(least, 0.5);
	}
	if (r > 1.0 || (left < 1.0 && texel_number(floor(at / max(square, 0.03)) + 300.0) > left * 1.3)) {
		discard;
	}
	if (broken >= 0.0 && broken < 1.0) {
		float turn = atan(off.y, off.x) / 6.28318 * CRACKS + 0.32 * sin(r * 7.0 + middle.x) + 0.14 * sin(r * 17.0 + middle.z);
		float away = abs(fract(turn) - 0.5) * 6.28318 / CRACKS * r * least;
		if (r > broken || away > max(square * 0.55, 0.05)) {
			discard;
		}
		ALBEDO = color.rgb;
		ALPHA = color.a;
	} else if (r < from) {
		if (dark.a <= 0.0) {
			discard;
		}
		ALBEDO = dark.rgb;
		ALPHA = dark.a * (broken >= 1.0 ? 1.0 : smoothstep(0.0, 1.0, r));
	} else {
		ALBEDO = color.rgb;
		ALPHA = color.a;
	}
}
