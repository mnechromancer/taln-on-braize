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
#include "res://shaders/kit_card_where.gdshaderinc"

// By number: the colour as it shows on the screen, and its kind times 51.
uniform sampler2D inks : filter_nearest, repeat_disable;
// A texel this many steps behind its neighbour is dark: an arm before a chest.
uniform float behind = 3.0;
// Taln is drawn as if he stood so many metres nearer: before whoever is between him and the eye (P2-109).
uniform float him_ahead = 0.0;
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
