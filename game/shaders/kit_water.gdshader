// Water on Roshar, as he remembers it (KitFerry, spec v1.72): in the ground's
// squares, darker the farther out, with long lines of light on it that go one
// step at a time and a broken edge along the shore.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 color : source_color = vec3(0.05, 0.2, 0.2);
uniform vec3 light : source_color = vec3(0.6, 0.5, 0.35);
// Where it begins (z).
uniform float shore = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_pos.xz;
	vec2 side = vec2(0.06);
	vec2 texel = floor(at / side);
	if (kit_texel > 0.0) {
		at += to_texel(at, side, texel);
	}
	float slow = floor(TIME * 6.0) / 6.0;
	float out_there = at.y - shore;
	float edge = out_there + kit_noise(vec2(at.x * 0.5, slow * 0.35)) * 1.1 + sin(slow * 0.9 + at.x * 0.2) * 0.35 - 0.9;
	if (edge < 0.0) {
		discard;
	}
	float far = clamp(out_there / 46.0, 0.0, 1.0);
	vec3 c = to_screen(color) * mix(1.12, 0.62, far);
	// Swell: long across, short along the way to him.
	float swell = kit_noise(vec2(at.x * 0.16 + slow * 0.25, at.y * 0.9 - slow * 0.6)) * 0.6 + kit_noise(vec2(at.x * 0.5 - slow * 0.4, at.y * 2.4)) * 0.4;
	c *= 0.82 + 0.4 * floor(swell * 5.0) / 5.0;
	vec3 shine = to_screen(mix(light, kit_air.rgb, 0.5));
	c = mix(c, shine, step(0.76, swell) * (0.35 + 0.4 * far));
	// Foam, twice: where it breaks and where it has just been.
	c = mix(c, to_screen(light) * 1.1, step(edge, 0.24) * 0.85 + step(abs(edge - 0.95), 0.07) * step(0.45, kit_noise(at * vec2(1.6, 0.6) + slow)) * 0.5);
	c *= kit_daylight(world_pos);
	ALBEDO = to_light(c);
	ROUGHNESS = 1.0;
}
