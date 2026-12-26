shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/braize_light.gdshaderinc"

// A figure as a small picture that faces the eye (P2-44): Taln, his army and
// the swarm on the four-kit run. FigurePictures (src/swarm/figure_pictures.h)
// draws the pictures and says in the instance's colour which one to show. Each
// pixel knows its ink, which way it looks and how far forward it is, so it is
// lit, and covered, as the model would be. The mesh is a quad one metre wide
// about its middle; the instance's origin is where the feet stand.

uniform sampler2DArray pictures : filter_nearest, repeat_disable;
// Every ink there is: its colour as it shows on the screen, and in alpha its kind, in steps of 51.
uniform sampler2D inks : filter_nearest, repeat_disable;
uniform float grain = 0.03;

// How much of an ink shows with no light on it, and how strongly the glowing ones do.
uniform float own_light = 0.42;
uniform float glow = 1.6;
uniform float flash_energy = 2.0;
// Taln's marks at rest.
uniform vec3 ember_color : source_color = vec3(1.0, 0.55, 0.2);
uniform vec3 buff_color : source_color = vec3(1.0, 0.55, 0.15);
uniform vec3 blight_color : source_color = vec3(0.48, 0.60, 0.23);
uniform vec3 stone_color : source_color = vec3(0.353, 0.337, 0.310);
uniform float fade_in_time = 0.3;

const int PLAIN = 0;
const int JOINT = 1;
const int SCAR = 2;
const int CRACK = 3;
const int HALF_LIT = 4;
const int LIT = 5;

varying vec2 on_card;
// The picture's lower left texel and its size; where that corner is from the feet, in texels; and its layer.
varying flat ivec4 picture;
varying flat vec2 corner;
varying flat int layer;
// Metres to a texel, and to a step of depth.
varying flat float texel;
varying flat float deep;
varying flat vec3 feet;
varying flat vec4 custom;

void vertex() {
	vec4 told = floor(COLOR + 0.5);
	picture = ivec4(ivec2(int(told.r) % 256, int(told.r) / 256), ivec2(int(told.g) % 256, int(told.g) / 256));
	layer = int(told.b) % 4096;
	corner = vec2(float(int(told.a) % 256 - 128), float(int(told.a) / 256 - 128));
	float big = length(MODEL_MATRIX[0].xyz);
	deep = grain * big;
	texel = deep * exp2(float(int(told.b) / 4096));
	feet = MODEL_MATRIX[3].xyz;
	custom = INSTANCE_CUSTOM;
	on_card = (VERTEX.xy + 0.5) * vec2(picture.zw);
	VERTEX = (VIEW_MATRIX * vec4(feet, 1.0)).xyz + vec3((corner + on_card) * texel, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

vec4 texel_at(ivec2 t) {
	if (any(lessThan(t, ivec2(0))) || any(greaterThanEqual(t, picture.zw))) {
		return vec4(0.0);
	}
	return texelFetch(pictures, ivec3(picture.xy + t, layer), 0);
}

void fragment() {
	ivec2 t = ivec2(floor(on_card));
	vec4 told = texel_at(t);
	int ink = int(told.r * 255.0 + 0.5);
	if (ink == 0) {
		discard;
	}
	// The middle of this pixel, where the model's surface was.
	float ahead = (told.a * 255.0 - 128.0) * deep;
	vec3 at = (VIEW_MATRIX * vec4(feet, 1.0)).xyz + vec3((corner + vec2(t) + 0.5) * texel, ahead);
	vec4 clip = PROJECTION_MATRIX * vec4(at, 1.0);
	DEPTH = clip.z / clip.w;
	LIGHT_VERTEX = at;
	vec2 tilt = (told.gb * 255.0 - 128.0) / 127.0;
	vec3 looks = normalize(vec3(tilt, sqrt(max(0.0, 1.0 - dot(tilt, tilt)))));
	NORMAL = looks;
	vec3 stands = (INV_VIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec3 out_to = normalize((INV_VIEW_MATRIX * vec4(looks, 0.0)).xyz);

	vec4 shown = texelFetch(inks, ivec2(ink, 0), 0);
	int kind = int(shown.a * 5.0 + 0.5);
	float flags = floor(custom.w / 10.0 + 0.001);
	float rooted = clamp(custom.w - flags * 10.0, 0.0, 1.0);
	float buffed = step(0.5, mod(flags, 2.0));
	float sick = step(1.5, flags);
	float flash = clamp(custom.y, 0.0, 1.0);

	vec3 c = to_light(shown.rgb);
	bool lit = kind >= HALF_LIT;
	if (lit) {
		vec3 light = mix(c, buff_color, buffed) * (kind == LIT ? glow : 0.6 * glow) * mix(1.0, 0.3, rooted);
		ALBEDO = vec3(0.0);
		EMISSION = light;
	} else {
		c = mix(c, blight_color * 0.5, sick * 0.6);
		c = mix(c, stone_color * 0.6, rooted * 0.7);
		ALBEDO = c;
		vec3 seep = kit_seep_at(stands.xz) * kit_below;
		float low = exp(-max(stands.y, 0.0) * 0.8);
		vec3 dim = to_screen(c) * (own_light + 0.18 * out_to.y) + seep * (0.22 * low * (1.0 - max(out_to.y, 0.0)));
		EMISSION = to_light(max(dim, vec3(0.0)));
		if (kind == SCAR || kind == CRACK) {
			EMISSION += ember_color * custom.x * (kind == CRACK ? 0.6 : 0.35);
		}
	}
	EMISSION += vec3(flash * flash_energy);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (custom.z < fade_in_time && bayer4(vec2(t)) > custom.z / fade_in_time) {
		discard;
	}
}
