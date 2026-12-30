// A figure of the four-kit run on a card: a picture of a 3D figure from one
// side, in texels of 3 cm (spec v1.58). The picture holds what each texel is
// made of, which way it faces and how far forward it is, so the map's light
// falls on it texel by texel, stone can stand before half of it, and it gets the
// same line and the same steps as the stone (kit_card.gdshaderinc).
shader_type spatial;
render_mode specular_disabled, cull_disabled, skip_vertex_transform;

#define OWN_LIGHT
#include "res://shaders/braize_light.gdshaderinc"
#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"
#include "res://shaders/kit_card.gdshaderinc"

// 256 by 256 a layer. R: the number of its ink, 0 nothing. G, B: which way it
// faces, along the card's right and up. A: how far forward in steps of 3 cm, 128 the card itself.
uniform sampler2DArray pictures : filter_nearest, repeat_disable;
// By number: the colour as it shows on the screen, and its kind times 51.
uniform sampler2D inks : filter_nearest, repeat_disable;
// Metres to a texel of the finest pictures, and to a step forward.
uniform float grain = 0.03;
// A texel this many steps behind its neighbour is dark: an arm before a chest.
uniform float behind = 3.0;
// One of his army, or of the people on Roshar, this near the eye (as at 60 degrees: farther off through the
// sight) is only his line, so he stands in nobody's aim. 0: never.
uniform float see_through = 0.0;
// The same in heights of his, for a giant: he fills the picture from farther off.
uniform float see_through_high = 0.0;
// So many heights of his from the eye not even his line is left: it would be steps right across the picture.
uniform float line_gone = 0.0;
// Taln this near the eye isn't drawn at all: the camera goes through him on its way into the sight.
uniform float him_gone = 0.0;
// Taln is drawn as if he stood so many metres nearer: before whoever is between him and the eye (P2-109).
uniform float him_ahead = 0.0;
// Over so many metres they go texel by texel: half of somebody is only noise.
uniform float thins_over = 0.4;
// The pictures are drawn from heights this many degrees apart.
uniform float lift_step = 15.0;
// What is left of a soldier's light once it is out.
uniform vec3 light_out : source_color = vec3(0.08, 0.08, 0.09);
uniform vec3 army_near : source_color = vec3(0.5, 0.6, 0.7);
// Taln seen from under the ice: so much brighter than anybody else there, and the line round him.
uniform float him_below = 1.0;
uniform vec3 him_below_line : source_color = vec3(0.043, 0.043, 0.055);

// A blow makes somebody white. Whoever is more than x metres high less so, and from y metres on only by z:
// right before the eye he would be a white wall.
uniform vec3 flash_big = vec3(100.0, 101.0, 1.0);

const int PLAIN = 0;
const int JOINT = 1;
const int SCAR = 2;
const int CRACK = 3;
const int HALF_LIT = 4;
const int LIT = 5;

varying vec2 on;
varying flat vec3 cell;
varying flat vec2 size;
varying flat vec3 corner;
varying flat vec3 right;
varying flat vec3 upward;
varying flat vec3 toward;
varying flat float big;
varying flat float deep;
varying flat vec4 custom;
varying flat float clear;
varying flat float gone;
varying flat float him;
// Sine and cosine of how much steeper the camera looks than the picture was drawn from.
varying flat vec2 leans_in;
// The picture's lower edge over his feet, in metres.
varying flat float above;

void vertex() {
	// Which picture: its corner and layer, how big it is, where that corner is from the feet, in texels.
	vec4 told = floor(COLOR + 0.5);
	cell = vec3(mod(told.r, 256.0), floor(told.r / 256.0), mod(told.b, 4096.0));
	size = vec2(mod(told.g, 256.0), floor(told.g / 256.0));
	vec2 from = vec2(mod(told.a, 256.0), floor(told.a / 256.0)) - 128.0;
	deep = grain * length(MODEL_MATRIX[0].xyz);
	big = deep * exp2(floor(told.b / 4096.0));
	custom = INSTANCE_CUSTOM;
	right = INV_VIEW_MATRIX[0].xyz;
	upward = INV_VIEW_MATRIX[1].xyz;
	toward = INV_VIEW_MATRIX[2].xyz;
	corner = MODEL_MATRIX[3].xyz + (right * from.x + upward * from.y) * big;
	float off = distance(corner + (right * size.x + upward * size.y) * big * 0.5, CAMERA_POSITION_WORLD) * 1.732 / abs(PROJECTION_MATRIX[1][1]);
	float high = size.y * big;
	float from_here = see_through > 0.0 ? max(see_through, see_through_high * high) : 0.0;
	clear = CAMERA_POSITION_WORLD.y < 0.0 ? 0.0 : clamp((from_here - off) / thins_over, 0.0, 1.0);
	gone = clear * clamp((line_gone * high - off) / thins_over, 0.0, 1.0);
	him = clamp((him_gone - off) / thins_over, 0.0, 1.0);
	// The picture is drawn from where the eye is, the card faces the way the camera looks. Right before it that is a
	// long way round: without this the head of whoever stands 1 m off would be behind the eye.
	vec3 eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	float tall = (size.y + from.y) * big;
	float flat_off = max(length(eye.xz), 0.01);
	float lift = atan(eye.y - tall * 0.5, flat_off);
	lift = atan(eye.y - tall * 0.5 / max(cos(lift), 0.4), flat_off);
	float drawn_from = radians(clamp(round(degrees(lift) / lift_step), -floor(80.0 / lift_step), floor(80.0 / lift_step)) * lift_step);
	float steeper = asin(clamp(toward.y, -1.0, 1.0)) - drawn_from;
	leans_in = vec2(sin(steeper), cos(steeper));
	above = from.y * big;
	// A texel more on every side, for the line.
	on = (VERTEX.xy + 0.5) * (size + 2.0) - 1.0;
	VERTEX = (VIEW_MATRIX * vec4(corner + (right * on.x + upward * on.y) * big, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// The texel's four numbers, 0 to 255; nothing past the picture's edge.
vec4 look(ivec2 t, vec3 of, vec2 most) {
	if (t.x < 0 || t.y < 0 || t.x >= int(most.x) || t.y >= int(most.y)) {
		return vec4(0.0);
	}
	return floor(texelFetch(pictures, ivec3(ivec2(of.xy) + t, int(of.z)), 0) * 255.0 + 0.5);
}

void fragment() {
	ivec2 t = ivec2(floor(on));
	vec4 here = look(t, cell, size);
	vec4 near[4] = vec4[](look(t + ivec2(0, 1), cell, size), look(t - ivec2(0, 1), cell, size), look(t + ivec2(1, 0), cell, size), look(t - ivec2(1, 0), cell, size));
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
	// They come up out of the ground texel by texel.
	if ((is_line && ahead < 0.5) || texel_number(vec2(t)) > custom.z / 0.3) {
		discard;
	}
	// The people of Roshar (KitPeople) say so in custom.z: their inks may be anybody's.
	bool is_folk = custom.z > 1.5;
	float ink = is_line ? whose : here.r;
	bool is_army = ink > float(foe_inks) + 0.5 && ink < float(army_inks) + 0.5;
	float away = is_folk || is_army ? (is_line ? gone : clear) : (ink > float(army_inks) + 0.5 ? him : 0.0);
	if (texel_number(vec2(t)) < away) {
		discard;
	}
	float forward = (is_line ? ahead - 1.0 : here.a) - 128.0;
	float high = (float(t.y) + 0.5) * big;
	vec3 at = corner + right * (float(t.x) + 0.5) * big + upward * high + toward * (forward * deep * leans_in.y + (above + high) * leans_in.x);
	bool is_him = !is_folk && ink > float(army_inks) + 0.5;
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	float nearer = is_him ? clamp(him_ahead / max(length(to_eye), 0.01), 0.0, 0.8) : 0.0;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + to_eye * nearer, 1.0);
	DEPTH = clip.z / clip.w;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// The outline pass knows a card by this and leaves it its own line.
	ROUGHNESS = 0.0;
	vec2 leans = (here.gb - 128.0) / 127.0;
	vec3 facing_card = vec3(leans, sqrt(max(1.0 - dot(leans, leans), 0.0)));
	NORMAL = is_line ? vec3(0.0, 0.0, 1.0) : facing_card;
	ALBEDO = vec3(0.0);
	bool is_him_below = is_him && CAMERA_POSITION_WORLD.y < 0.0;
	if (is_line && is_him_below) {
		EMISSION = him_below_line;
	} else if (is_line) {
		EMISSION = is_folk ? mix(card_line, army_near, clear) : mix(card_line_of(whose), army_near, clear * step(float(foe_inks) + 0.5, whose) * step(whose, float(army_inks) + 0.5));
	} else {
		vec4 made = texelFetch(inks, ivec2(int(here.r), 0), 0);
		vec3 c = made.rgb;
		int kind = int(made.a * 5.0 + 0.5);
		float flags = floor(custom.w / 10.0 + 0.001);
		float rooted = clamp(custom.w - flags * 10.0, 0.0, 1.0);
		float sick = step(1.5, flags);
		if (kind == PLAIN) {
			c = mix(c, card_blight * (0.6 + dot(c, vec3(0.5))), sick * 0.6);
		} else if (mod(flags, 2.0) > 0.5) {
			c = card_buff;
		}
		// A soldier who has only so long (The Muster): his light is what is left of it.
		bool is_going = is_army && !is_folk && kind != PLAIN && custom.x < 1.0;
		if (is_going) {
			c = mix(light_out, c, custom.x);
		}
		c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))), rooted * 0.8);
		vec3 facing = normalize(right * facing_card.x + upward * facing_card.y + toward * facing_card.z);
		vec3 shown = card_shown(c, at, facing, bare, CAMERA_POSITION_WORLD.y < 0.0);
		shown *= is_him_below ? him_below : 1.0;
		if (ahead > here.a + behind) {
			shown *= 0.55;
		}
		float own = kind == LIT ? 1.0 : (kind == JOINT ? 0.8 : (kind == HALF_LIT ? 0.55 : (kind == PLAIN ? 0.0 : clamp(custom.x * (kind == SCAR ? 0.7 : 1.0), 0.15, 1.0))));
		own *= is_going ? custom.x : 1.0;
		if (kind == SCAR || kind == CRACK) {
			c = mix(c, to_screen(card_ember), own);
		}
		shown = mix(card_steps(shown), c * 1.05, own * (1.0 - 0.8 * rooted));
		shown = mix(shown, vec3(1.0, 0.95, 0.88), clamp(custom.y, 0.0, 1.0) * mix(1.0, flash_big.z, smoothstep(flash_big.x, flash_big.y, size.y * big)));
		EMISSION = to_light(shown);
		ALBEDO = to_light(c) * (1.0 - own) * mix(1.0, 0.8 * kit_daylight(at), kit_day);
	}
}

// Lamps, in the stone's steps. A figure is round, so some of it goes past the edge.
void light() {
	float i = clamp(0.15 + 0.85 * dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (braize_light_steps > 0) {
		float steps = float(braize_light_steps) * 2.0;
		i = clamp(floor(i * steps + 0.5) / steps, 0.0, 1.0);
	}
	DIFFUSE_LIGHT += i * LIGHT_COLOR / PI;
}
