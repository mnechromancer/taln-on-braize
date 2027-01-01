// What shines by itself on a solid thing of the four-kit run (P2-48): a split in
// a stone, the core that shows between two, the sign over a seam. In squares of
// the ground's size that lie on the thing, and in flat steps: embers that come
// and go, and an edge of its other colour.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
// How much of it lives, 0 dark.
uniform float lit = 1.0;
uniform float beat = 1.0;
// 1 all of it, 0 gone: it goes square by square.
uniform float left = 1.0;

// Higher than 0: it goes with a stone that is cut down to its foot where it stands in his way (kit_stone).
uniform float raised_by_him = 0.0;
uniform float foot_high = 0.3;
// Higher than 0: it hangs under the map, and nothing of it is drawn so near before him (KitRoots).
uniform float clear = 0.0;
// How far its end swings for each metre it is long, and how much light is left of it a metre farther down (1: all).
uniform float sways = 0.0;
uniform float sway_speed = 1.0;
uniform float sway_from = 0.0;
uniform float dims = 1.0;
// How much wider it is drawn for each metre it is off: a thin thing far off would be nothing but its outline.
uniform float widens = 0.0;
// So near the eye (metres) nothing of it is drawn: the big ones of theirs (P2-115).
uniform float eye_room = 0.0;
// And nothing of it so near to the line from the eye to him (P2-117).
uniform float him_room = 0.0;
// Where the middle of a piece is that has its origin somewhere else: by that it is in the way or not.
instance uniform vec3 own_middle = vec3(0.0);

varying vec3 own_pos;
varying vec3 world_pos;
varying vec2 stands;

void vertex() {
	if (sways > 0.0) {
		float down = max(-VERTEX.y, 0.0);
		float by = TIME * sway_speed + sway_from;
		VERTEX.xz += vec2(sin(by - down * 0.32), cos(by * 0.8 - down * 0.27)) * sways * down;
		VERTEX += NORMAL * widens * distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stands = (MODEL_MATRIX * vec4(own_middle, 1.0)).xz;
	own_pos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	if (raised_by_him > 0.0 && kit_him.w > 0.0 && kit_hides_him(CAMERA_POSITION_WORLD, stands, world_pos, raised_by_him, foot_high)) {
		discard;
	}
	if (clear > 0.0 && kit_before_him(CAMERA_POSITION_WORLD, world_pos, clear)) {
		discard;
	}
	if (him_room > 0.0 && kit_him.w > 0.0 && kit_before_him(CAMERA_POSITION_WORLD, world_pos, him_room)) {
		discard;
	}
	if (eye_room > 0.0 && kit_at_the_eye(CAMERA_POSITION_WORLD, world_pos, eye_room)) {
		discard;
	}
	vec3 out_of = normalize(cross(dFdy(own_pos), dFdx(own_pos)));
	vec3 across = abs(out_of.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), out_of));
	vec3 along = cross(out_of, across);
	vec2 on = vec2(dot(own_pos, across), dot(own_pos, along));
	vec2 side;
	vec2 texel = floor(on / 0.02);
	if (kit_texel > 0.0) {
		on += to_texel(on, side, texel);
	}
	if (left < 1.0 && texel_number(texel + 300.0) > left) {
		discard;
	}
	// Slow waves up it, broken by the chips.
	float wave = sin(on.y * 2.3 - TIME * 2.1 * beat) * 0.5 + sin(on.x * 3.1 + on.y * 1.7 + TIME * 1.3 * beat) * 0.35;
	float much = 0.5 + 0.4 * wave + (chip(texel).x - 0.5) * 0.5;
	vec3 c = to_screen(color);
	vec3 shown = much > 0.78 ? to_screen(core) : (much > 0.4 ? c : c * 0.62);
	float dim = dims < 1.0 ? pow(dims, max(-world_pos.y, 0.0)) : 1.0;
	ALBEDO = to_light(shown * (0.16 + 0.84 * lit) * dim);
}
