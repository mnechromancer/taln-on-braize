// A line of light on the four-kit run (P2-48): a bolt's way, an arc of a blow.
// It lies along its own Z, turns its flat side to the eye, is cut into the
// ground's squares and goes out square by square, thinnest where it began.
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
// 1 as it is drawn, 0 gone.
uniform float left = 1.0;

varying vec2 on;
varying flat vec2 size;

void vertex() {
	vec3 along = MODEL_MATRIX[2].xyz;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(along));
	vec3 at = MODEL_MATRIX[3].xyz + along * (UV.y - 0.5);
	// Room for whole squares at the edges.
	float wide = size.x + 0.12;
	vec3 aside = normalize(cross(along, CAMERA_POSITION_WORLD - at));
	on = vec2((UV.x - 0.5) * wide, UV.y * size.y);
	VERTEX = (VIEW_MATRIX * vec4(at + aside * on.x, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 side = vec2(0.02);
	vec2 texel = floor(on / side);
	vec2 at = on;
	if (kit_texel > 0.0) {
		at += to_texel(on, side, texel);
	}
	// Its -Z end is where it was going.
	float ahead = 1.0 - at.y / max(size.y, 0.01);
	float half_wide = max(size.x * 0.5 * (0.35 + 0.65 * ahead), side.x * 0.5);
	float r = abs(at.x) / half_wide;
	if (r > 1.0 || texel_number(vec2(texel.x + 40.0, floor(texel.y / 3.0))) > left * 1.6 * (0.45 + 0.55 * ahead) + 0.02) {
		discard;
	}
	ALBEDO = to_light(r < 0.5 && left > 0.35 ? to_screen(core) : to_screen(color));
}
