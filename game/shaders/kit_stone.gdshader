// Stone on the four-kit run (spec v1.56): the map, what Earthshaper raises, the
// army. With kit_below at 0 it is braize_flat, colour for colour. At 1 the
// light comes up from the cracks in the ground: cold at a stone's foot, red near
// Braize's own, and lost higher up. What belongs to a kit keeps its colour.
shader_type spatial;
render_mode specular_disabled;

#define OWN_LIGHT
#include "res://shaders/braize_light.gdshaderinc"
#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_cracks.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

global uniform vec4 braize_seam_color;
global uniform float braize_seam_cell;
global uniform float braize_seam_width;
global uniform float braize_seam_share;
global uniform float braize_seam_glow;

uniform vec3 base : source_color = vec3(0.16, 0.16, 0.15);
uniform vec3 albedo : source_color = vec3(0.35, 0.34, 0.31);
// Only the ground cracks.
uniform bool seams = false;
// Each of many has its own shade, in the instance's colour.
uniform bool shaded = false;
// Each stone of one model has its own shade, in COLOR_0's red.
uniform bool toned = false;
// Share of a model's slabs with a light in the crack round them, its colour, and how much it shines now.
uniform float veins = 0.0;
uniform vec3 vein : source_color = vec3(1.0, 0.2, 0.3);
uniform float vein_lit = 1.0;
uniform float vein_cell = 1.7;
// The light from below along its outer edges.
uniform float rim = 0.3;
// The ground's light over its own colour, and round a crack.
uniform float ground_lift = 0.42;
uniform float pool = 0.42;
// How much one slab differs from the next, the ash that lies on them, and which way (a unit vector).
uniform float slabs = 1.0;
uniform float ash = 0.0;
uniform vec2 ash_way = vec2(0.0, 1.0);
uniform vec3 ash_color : source_color = vec3(0.38, 0.34, 0.28);
// How far a crack is over white, for the glow.
uniform float power = 1.0;
// His own light, where he struck the ground.
// Beyond this (as map_in) the ground goes dark.
uniform vec4 ground_in = vec4(0.0);
// Where he can go (least x and z, most x and z). When the camera backs out past
// it, what stands between is not drawn: only for the map's edge.
uniform vec4 map_in = vec4(0.0);
// How high he raised it (metres), 0 for what isn't his. Between the camera and him
// only its foot is drawn, unless the camera looks over it.
uniform float raised_by_him = 0.0;
uniform float foot_high = 0.3;
// Whoever of theirs stands behind it shows through (P2-125): what he raised as Earthshaper.
uniform bool shows_through = false;
// Higher than 0: it hangs under the map, and nothing of it is drawn so near before him (KitRoots).
uniform float clear = 0.0;
// So near the eye (metres) nothing of it is drawn: the big ones of theirs (P2-115).
uniform float eye_room = 0.0;
// And nothing of it so near to the line from the eye to him (P2-117).
uniform float him_room = 0.0;
// Where the middle of a piece is that has its origin somewhere else: by that it is in the way or not.
instance uniform vec3 own_middle = vec3(0.0);
uniform vec3 ember : source_color = vec3(1.0, 0.42, 0.12);
// By day: what grows, and what the rain leaves on everything.
uniform vec3 grass : source_color = vec3(0.13, 0.18, 0.05);
uniform vec3 crem : source_color = vec3(0.08, 0.05, 0.04);
// In layers, as rock on Roshar is, and how much grows on top of it.
uniform float layers = 0.0;
uniform float mossy = 0.0;

varying vec3 world_pos;
varying float shade;
// Which square of the surface this is, for light().
varying vec2 square;
// Its own metres, and which way it is turned: the squares stay on it when it moves.
varying vec3 own_pos;
varying flat vec3 own_x;
varying flat vec3 own_y;
varying flat vec3 own_z;
// Where it stands, for what is left out as a whole.
varying flat vec2 stands;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 long = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	own_pos = VERTEX * long;
	stands = (MODEL_MATRIX * vec4(own_middle, 1.0)).xz;
	own_x = MODEL_MATRIX[0].xyz / long.x;
	own_y = MODEL_MATRIX[1].xyz / long.y;
	own_z = MODEL_MATRIX[2].xyz / long.z;
	shade = shaded || toned ? COLOR.r : 1.0;
}

// How far to the nearest crack through a solid thing, and a number for whoever
// is on this side of it: the cells of the ground's cracks, in three dimensions.
vec2 crack_in(vec3 at) {
	vec3 n = floor(at);
	vec3 f = at - n;
	vec4 first = vec4(8.0);
	float second = 8.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 g = vec3(float(i), float(j), float(k));
				vec3 cell = n + g;
				vec3 r = g + fract(sin(vec3(dot(cell, vec3(127.1, 311.7, 74.7)), dot(cell, vec3(269.5, 183.3, 246.1)), dot(cell, vec3(113.5, 271.9, 124.6)))) * 43758.5453) - f;
				float d = length(r);
				if (d < first.x) {
					second = first.x;
					first = vec4(d, cell);
				} else {
					second = min(second, d);
				}
			}
		}
	}
	return vec2((second - first.x) * 0.5, fract(sin(dot(first.yzw, vec3(12.9898, 78.233, 37.719))) * 43758.5453));
}

vec3 from_below(vec3 world_at, vec3 facing, vec3 view, bool under) {
	vec3 own = to_screen(base);
	float ours = kit_signal(own);
	vec3 c = mix(mix(own, to_screen(albedo), 0.35), own * 1.25, ours) * shade;
	vec3 struck = kit_struck(world_at.xz);
	vec3 seep = mix(kit_seep_at(world_at.xz), to_screen(ember), struck.b * 0.7);
	float open = kit_open(world_at.xz) + struck.r * 1.4;
	float edge = pow(1.0 - clamp(dot(facing, view), 0.0, 1.0), 2.6);
	if (under && clear > 0.0) {
		// What hangs in the dark gets what comes down through the ice, less the deeper it is.
		return (c * (0.34 + 0.5 * abs(facing.x) + 0.3 * max(facing.y, 0.0)) + kit_seep_at(world_at.xz) * edge * 0.3) * (0.25 + 1.25 * exp(world_at.y * 0.16));
	}
	if (under) {
		return c * (0.12 + 0.34 * max(-facing.y, 0.0) + 0.2 * abs(facing.x)) + c * ours * 0.3;
	}
	float top = smoothstep(0.5, 0.9, facing.y);
	float foot = kit_foot(world_at, open);
	vec3 plain = c * (0.24 + 0.1 * facing.x + 0.22 * top) + kit_rises(seep, foot, facing, 0.62);
	vec3 kept = c * (0.62 + 0.12 * facing.x + 0.22 * top) + seep * foot * 0.12;
	return mix(plain, kept, ours) + seep * edge * rim;
}

// The colour of a stone by day, before any light.
vec3 day_stone(vec3 own, vec3 at, vec3 facing) {
	vec3 c = own * shade;
	float ours = kit_signal(to_screen(base));
	if (layers > 0.0) {
		float band = floor((at.y + 0.35 * kit_noise(at.xz * 0.35)) / 0.42);
		c *= mix(1.0, 0.8 + 0.4 * texel_number(vec2(band, 7.0)), layers);
		// What the rain left runs down from the top and lies at the foot.
		c = mix(c, to_screen(crem), layers * (1.0 - ours) * 0.55 * smoothstep(0.9, 0.0, at.y));
	}
	float top = smoothstep(0.6, 0.9, facing.y);
	return mix(c, to_screen(grass), mossy * top * smoothstep(0.35, 0.6, kit_noise(at.xz * 0.5)));
}

vec3 day_ground(vec2 at, vec2 side) {
	vec2 crack = crack_at(at);
	vec3 struck = kit_struck(at);
	vec3 rock = mix(to_screen(base), to_screen(albedo), 0.25 + 0.5 * kit_noise(at * 0.07 + 3.0) + 0.18 * crack.y);
	rock = mix(rock, to_screen(crem), 0.5 * smoothstep(0.55, 0.8, kit_noise(at * 0.09 + 21.0)));
	float grown = kit_grown(at) * (1.0 - struck.r);
	vec3 c = mix(rock, to_screen(grass) * (0.85 + 0.3 * crack.y), grown * 0.85);
	// The rain fills the cracks up, so they are only darker.
	c *= 1.0 - 0.3 * crack_line(crack.x, 0.35, at, side) * (1.0 - grown);
	c *= mix(1.0, 0.45, max(struck.g, struck.r * 0.5));
	c *= mix(1.0, 0.68, kit_storm.z);
	if (ground_in.z > ground_in.x) {
		vec2 out_by = max(ground_in.xy - at, at - ground_in.zw);
		c = mix(c, to_screen(kit_air.rgb) * 0.8, 0.8 * smoothstep(0.0, 26.0, max(out_by.x, out_by.y)));
	}
	return c;
}

vec3 ground_from_below(vec2 at, vec2 side) {
	vec2 crack = crack_at(at);
	vec3 struck = kit_struck(at);
	float open = max(kit_open(at), struck.r);
	float hot = kit_heat(at);
	float own = 0.5 + (crack.y - 0.5) * slabs;
	vec3 c = to_screen(mix(base, albedo, 0.1 + 0.35 * own)) * (0.8 + 0.45 * own);
	float laid = 0.0;
	if (ash > 0.0) {
		// In long low waves, thickest between the cracks.
		vec2 lies = vec2(dot(at, vec2(ash_way.y, -ash_way.x)), dot(at, ash_way));
		laid = ash * smoothstep(0.46, 0.68, kit_noise(lies * vec2(0.34, 0.045)) * 0.75 + kit_noise(lies * vec2(1.1, 0.16) + 9.0) * 0.25);
		laid *= (1.0 - struck.r) * smoothstep(0.05, 0.6, crack.x);
		c = mix(c, to_screen(ash_color) * 0.86, laid * 0.6);
	}
	float beat = 0.66 + 0.34 * sin(at.y * 0.32 - TIME * 1.7);
	float lit = open * exp(-crack.x * 1.05);
	if (ground_in.z > ground_in.x) {
		vec2 out_by = max(ground_in.xy - at, at - ground_in.zw);
		float dark = mix(1.0, 0.22, smoothstep(0.0, 9.0, max(out_by.x, out_by.y)));
		lit *= dark;
		beat *= dark;
		c *= mix(0.6, 1.0, dark);
	}
	float line = max(crack_line(crack.x, open, at, side), struck.g);
	vec3 seep = mix(kit_seep_at(at), to_screen(ember), struck.b);
	float deep = crack_deep(at);
	if (deep > 0.0) {
		// Down there it is black, and the light is at the bottom.
		c *= 0.12;
		lit = max(lit, 0.6) * deep * 2.0;
		line *= step(deep, 0.3);
	}
	vec3 shown = c * (ground_lift + 0.5 * lit) + seep * mix(beat, 1.0, struck.r) * (line * mix(0.42 + 0.5 * open, 1.1 + struck.r * 0.5, hot) * mix(1.0, power, line) + lit * pool);
	// Never so bright that its colour is lost.
	return shown * min(1.0, power / max(max(shown.r, shown.g), max(shown.b, 0.001)));
}

void fragment() {
	// kit_card_behind knows it by this.
	ROUGHNESS = shows_through ? 0.5 : 1.0;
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
	if (map_in.z > map_in.x) {
		vec2 out_by = max(map_in.xy - CAMERA_POSITION_WORLD.xz, CAMERA_POSITION_WORLD.xz - map_in.zw);
		float past = max(out_by.x, out_by.y);
		// In pieces, as at the eye: every other pixel of it had a black line of its own.
		if (past > -1.5 && kit_at_the_eye(CAMERA_POSITION_WORLD, world_pos, (past + 1.5) * 1.8 + 2.0)) {
			discard;
		}
	}
	if (kit_below > 0.5) {
		vec3 flat_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		if (dot(flat_normal, VIEW) < 0.0) {
			flat_normal = -flat_normal;
		}
		vec3 at = world_pos;
		vec2 side = vec2(0.0);
		vec2 texel = vec2(0.0);
		vec3 own_at = own_pos;
		if (kit_texel > 0.0) {
			vec3 out_of = normalize(cross(dFdy(own_pos), dFdx(own_pos)));
			if (seams) {
				at.xz += to_texel(at.xz, side, texel);
			} else if (shaded && abs(out_of.y) > 0.8) {
				// The tops of columns that stand together lie one way, or a ledge looks knitted.
				at.xz += to_texel(at.xz, side, texel);
				texel += floor(shade * 97.0) * 8.0;
			} else {
				// Two ways along this face, by the stone's own up.
				vec3 across = abs(out_of.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), out_of));
				vec3 along = cross(out_of, across);
				vec2 by = to_texel(vec2(dot(own_pos, across), dot(own_pos, along)), side, texel);
				vec3 moved = across * by.x + along * by.y;
				own_at += moved;
				at += own_x * moved.x + own_y * moved.y + own_z * moved.z;
			}
			LIGHT_VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		}
		square = texel;
		if (veins > 0.0) {
			vec2 crack = crack_in(own_at / vein_cell);
			float away = crack.x * vein_cell;
			float wide = max(side.x, 0.03);
			if (crack.y < veins && away < wide * 1.5) {
				float beats = 0.75 + 0.25 * sin(own_at.y * 1.3 - TIME * 1.6 + crack.y * 40.0);
				EMISSION = to_light(to_screen(vein) * (away < wide * 0.75 ? 1.0 : 0.5) * beats) * vein_lit;
			}
		}
		vec2 of = chip(texel);
		if (kit_day > 0.5) {
			vec3 up = vec3(0.0, 1.0, 0.0);
			if (seams) {
				vec3 c = day_ground(at.xz, side);
				vec3 struck = kit_struck(at.xz);
				ALBEDO = to_light(c) * kit_daylight(at);
				EMISSION = to_light(in_shades(kit_by_day(c, at, up), texel, of)) + to_light(mix(to_screen(kit_seep_at(at.xz)), to_screen(ember), struck.b)) * struck.g * struck.r * 0.8;
			} else {
				NORMAL = flat_normal;
				vec3 facing = normalize((INV_VIEW_MATRIX * vec4(flat_normal, 0.0)).xyz);
				vec3 c = day_stone(to_screen(mix(albedo, base, kit_signal(to_screen(base)) * 0.7)), at, facing);
				ALBEDO = to_light(c) * kit_daylight(at);
				IRRADIANCE = vec4(to_light(in_shades(kit_by_day(c, at, facing), texel, of)) / max(ALBEDO, vec3(0.01)), 1.0);
			}
		} else if (seams) {
			ALBEDO = albedo;
			EMISSION = to_light(in_shades(ground_from_below(at.xz, side), texel, of));
		} else {
			NORMAL = flat_normal;
			vec3 facing = normalize((INV_VIEW_MATRIX * vec4(flat_normal, 0.0)).xyz);
			vec3 view = normalize(CAMERA_POSITION_WORLD - at);
			ALBEDO = mix(albedo, base, kit_signal(to_screen(base)) * 0.7) * shade;
			// As the light that falls on it, not its own: so corners darken (the
			// environment's ambient occlusion) and bounce their colour.
			IRRADIANCE = vec4(to_light(in_shades(from_below(at, facing, view, CAMERA_POSITION_WORLD.y < 0.0), texel, of)) / max(ALBEDO, vec3(0.02)), 1.0);
		}
	} else {
		ALBEDO = albedo * shade;
		EMISSION = base * shade;
		if (seams && braize_seam_glow > 0.0 && braize_seam_cell > 0.0) {
			vec2 crack = crack_at(world_pos.xz * crack_cell / braize_seam_cell);
			float lit = step(crack.y, braize_seam_share) * step(crack.x * braize_seam_cell / crack_cell, braize_seam_width * 0.5);
			EMISSION += braize_seam_color.rgb * braize_seam_glow * lit;
		}
	}
}

// braize_light's, but the pattern at its edges goes by the surface's squares.
void light() {
	float i = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (braize_light_steps > 0) {
		float steps = float(braize_light_steps) * (kit_texel > 0.0 ? 2.0 : 1.0);
		float t = ((kit_texel > 0.0 ? fract(chip(square).x * 7.0) : bayer4(FRAGCOORD.xy)) - 0.5) * braize_dither;
		i = clamp(floor(i * steps + 0.5 + t) / steps, 0.0, 1.0);
	}
	DIFFUSE_LIGHT += i * LIGHT_COLOR / PI;
}
