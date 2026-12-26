// Haze over the cracks on the four-kit run (spec v1.56), for a FogVolume: the
// light out of the ground hangs in it, and so does the red round Braize's stones.
shader_type fog;

// Fog has no neighbouring pixels to ask about, so no crack_line.
#define IN_FOG

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_cracks.gdshaderinc"

// How thick it is at the ground, how high it goes, and how bright a crack makes it.
uniform float thick = 0.05;
uniform float tall = 1.6;
uniform float glow = 1.0;
uniform vec3 ember : source_color = vec3(1.0, 0.42, 0.12);

void fog() {
	vec2 at = WORLD_POSITION.xz;
	vec3 struck = kit_struck(at);
	float open = max(kit_open(at), struck.r);
	float near = exp(-crack_at(at).x * 0.8) * open;
	// It drifts: thicker here and there.
	float drift = 0.75 + 0.25 * sin(at.x * 0.21 + TIME * 0.35) * sin(at.y * 0.17 - TIME * 0.28);
	float low = exp(-max(WORLD_POSITION.y, 0.0) / (tall * (1.0 + struck.r * 1.5)));
	vec3 seep = mix(to_light(kit_seep_at(at)), ember, struck.b);
	DENSITY = thick * low * drift * (0.35 + near + struck.r);
	ALBEDO = vec3(0.55, 0.57, 0.62);
	EMISSION = seep * glow * (near + struck.r * 0.8 + 0.12 * kit_heat(at)) * low;
}
