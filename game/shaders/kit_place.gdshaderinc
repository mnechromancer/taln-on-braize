// The four-kit run's light from below (spec v1.56), shared by its stone, its
// ground, the ice under it and the swarm: cold light out of the cracks in the
// ground, red near Braize's own stones. KitPlace sets these; in every other
// scene they stay 0 and nothing changes. Colours are worked out as they show on
// the screen and turned to light at the end.

global uniform float kit_below;
global uniform vec4 kit_seep;
global uniform vec4 kit_hot;
// Where up to four foe stones stand (x, z), how far their red goes, and 0 once one is down.
global uniform vec4 kit_foe_a;
global uniform vec4 kit_foe_b;
global uniform vec4 kit_foe_c;
global uniform vec4 kit_foe_d;
// Where the ground was struck (KitMarks draws them): how far it is open, the
// splits, and how much of the light is Taln's own. On the map from kit_marks_on.xy, kit_marks_on.zw across.
global uniform sampler2D kit_marks : filter_linear, repeat_disable;
global uniform vec4 kit_marks_on;

// By day (Roshar as he remembers it, spec v1.72): 1 there, 0 on Braize, where
// all of the above is as it was. The colour of the air, where he is, and a
// storm: how far west it has come (x), how dark it is there, how wet the ground
// is, and how much of it can be seen coming.
global uniform float kit_day;
global uniform vec4 kit_air;
global uniform vec4 kit_him;
global uniform vec4 kit_storm;

vec3 to_screen(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
}

vec3 to_light(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

float kit_red(vec4 stone, vec2 at) {
	return stone.w * smoothstep(stone.z, stone.z * 0.35, distance(at, stone.xy));
}

float kit_heat(vec2 at) {
	return max(kit_red(kit_foe_a, at), max(kit_red(kit_foe_b, at), max(kit_red(kit_foe_c, at), kit_red(kit_foe_d, at))));
}

vec3 kit_struck(vec2 at) {
	vec2 on = (at - kit_marks_on.xy) / kit_marks_on.zw;
	return all(greaterThan(on, vec2(0.0))) && all(lessThan(on, vec2(1.0))) ? textureLod(kit_marks, on, 0.0).rgb : vec3(0.0);
}

// The light that comes up here, as a colour on the screen.
vec3 kit_seep_at(vec2 at) {
	return mix(to_screen(kit_seep.rgb), to_screen(kit_hot.rgb) * 0.8, kit_heat(at));
}

// How open the ground is: some stretches crack wide, others hardly.
float kit_open(vec2 at) {
	return smoothstep(-0.25, 0.75, sin(at.x * 0.13 + sin(at.y * 0.09) * 1.7) * 0.6 + sin(at.y * 0.061 + 2.0) * 0.5);
}

// How much of the light from below reaches something that far up, facing that
// way: most at its foot, least on its top.
float kit_foot(vec3 at, float open) {
	return exp(-max(at.y, 0.0) * 0.3) * (0.45 + open);
}

vec3 kit_rises(vec3 seep, float foot, vec3 facing, float much) {
	return seep * (much * foot + 0.05) * (1.0 - smoothstep(0.5, 0.9, facing.y) * 0.75) * (0.75 + 0.25 * facing.x);
}

float kit_signal(vec3 c) {
	float top = max(c.r, max(c.g, c.b));
	return smoothstep(0.3, 0.6, top > 0.0 ? (top - min(c.r, min(c.g, c.b))) / top : 0.0);
}

// How much of the day is left here: the storm takes it.
float kit_daylight(vec3 at) {
	float in_it = smoothstep(kit_storm.x - 5.0, kit_storm.x + 3.0, at.x) * kit_storm.y;
	return mix(1.0 - 0.35 * kit_storm.w, 0.42, in_it);
}

float kit_noise(vec2 at) {
	vec2 n = floor(at);
	vec2 f = at - n;
	f = f * f * (3.0 - 2.0 * f);
	vec4 of = fract(sin(vec4(dot(n, vec2(12.9898, 78.233)), dot(n + vec2(1.0, 0.0), vec2(12.9898, 78.233)),
			dot(n + vec2(0.0, 1.0), vec2(12.9898, 78.233)), dot(n + vec2(1.0), vec2(12.9898, 78.233)))) * 43758.5453);
	return mix(mix(of.x, of.y, f.x), mix(of.z, of.w, f.x), f.y);
}

// How much grows here, 0 to 1: in the lee of things and in patches.
float kit_grown(vec2 at) {
	return smoothstep(0.5, 0.66, kit_noise(at * 0.13) * 0.7 + kit_noise(at * 0.41 + 9.0) * 0.3);
}

// What the air gives something of this colour that faces this way.
vec3 kit_by_day(vec3 c, vec3 at, vec3 facing) {
	float top = smoothstep(0.3, 0.9, facing.y);
	return c * mix(vec3(1.0), to_screen(kit_air.rgb) * 1.25, 0.5) * (0.4 + 0.2 * top - 0.07 * facing.x) * kit_daylight(at);
}

// Whether a thing so high that stands there is in the way of his back: nearer
// than he is, about the line from the camera to him, wider toward him, and not
// well below that line. Only its foot is drawn then.
bool kit_hides_him(vec3 eye, vec2 stands, vec3 at, float high, float foot) {
	vec2 to_him = kit_him.xz - eye.xz;
	float far = max(length(to_him), 0.01);
	vec2 way = to_him / far;
	vec2 here = stands - eye.xz;
	float ahead = dot(here, way);
	float beside = abs(here.x * way.y - here.y * way.x);
	float line = mix(eye.y, kit_him.y + 1.2, clamp(ahead / far, 0.0, 1.0));
	float over = smoothstep(high + 0.8, high + 2.0, line);
	float cut = mix(foot, high * 1.5, max(over, 1.0 - kit_him.w));
	return ahead < far - 0.9 && beside < 2.6 + 0.9 * max(ahead, 0.0) && at.y > cut;
}

// Whether this place is so near to the line from the eye to him that it would hide him: for what hangs under the map, and the big ones of theirs. In pieces of 20 cm.
bool kit_before_him(vec3 eye, vec3 at, float clear) {
	vec3 to_him = kit_him.xyz + vec3(0.0, 0.8, 0.0) - eye;
	float along = clamp(dot(at - eye, to_him) / max(dot(to_him, to_him), 0.01), 0.0, 1.0);
	return along < 0.97 && distance(floor(at / 0.2 + 0.5) * 0.2, eye + to_him * along) < clear;
}

// Whether this place is so near the eye that it would be all there is to see. In pieces of 20 cm, so that its edge is broken.
bool kit_at_the_eye(vec3 eye, vec3 at, float room) {
	return distance(floor(at / 0.2 + 0.5) * 0.2, eye) < room;
}
