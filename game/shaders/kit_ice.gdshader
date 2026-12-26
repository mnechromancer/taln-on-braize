// The ground from under it (spec v1.56): dark ice with the cracks lit in it.
// Straight up he sees through it; toward the horizon it closes.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_cracks.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.1, 0.125, 0.18);
uniform vec3 thin : source_color = vec3(0.17, 0.2, 0.28);
uniform vec3 far_off : source_color = vec3(0.035, 0.04, 0.06);
// How much of what stands above is hidden: straight up, and near the horizon.
uniform float least = 0.3;
uniform float most = 0.93;
uniform vec3 ember : source_color = vec3(1.0, 0.42, 0.12);
uniform float fade = 0.016;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_pos.xz;
	vec2 side = vec2(0.0);
	vec2 texel;
	if (kit_texel > 0.0) {
		at += to_texel(at, side, texel);
	}
	vec3 way = world_pos - CAMERA_POSITION_WORLD;
	float off = length(way);
	float up = clamp(abs(way.y) / off, 0.0, 1.0);
	vec2 crack = crack_at(at);
	vec3 struck = kit_struck(at);
	float open = max(kit_open(at), struck.r);
	float line = max(crack_line(crack.x, open, at, side), struck.g);
	float beat = 0.7 + 0.3 * sin(at.y * 0.32 - TIME * 1.7);
	vec3 lit = mix(to_screen(kit_seep.rgb) * 1.5, to_screen(kit_hot.rgb) * 1.35, kit_heat(at) * 0.85);
	lit = mix(lit, to_screen(ember) * 1.4, struck.b);
	vec3 c = mix(to_screen(deep), to_screen(thin), exp(-crack.x * 0.9)) + lit * line * beat;
	float a = max(mix(most, least, smoothstep(0.05, 0.6, up)), line);
	float gone = 1.0 - exp(-off * fade);
	ALBEDO = to_light(mix(c, to_screen(far_off), gone));
	ALPHA = max(a, gone);
}
