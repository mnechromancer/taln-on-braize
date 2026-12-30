// What shows of theirs through stone he raised himself (P2-125, spec v2.39): the
// line round each of them, and a little of what is inside it. Drawn again after
// everything else, and only where one of his own walls or towers stands before
// them (kit_stone says which by its roughness). Stone that was there before hides them.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"
#include "res://shaders/kit_card_where.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest, repeat_disable;
// By the number of its ink: up to this one it is one of theirs.
uniform int foe_inks = 0;
uniform vec3 color : source_color = vec3(0.6, 0.3, 1.0);
// How much of the line shows, and of what is inside it.
uniform float line_shows = 0.0;
uniform float fill_shows = 0.0;
// So many metres behind the front of the stone, at least.
uniform float behind_by = 0.3;
// The roughness of what he raised (kit_stone).
const float HIS_STONE = 0.5;

void fragment() {
	if (abs(texture(normal_tex, SCREEN_UV).a - HIS_STONE) > 0.03) {
		discard;
	}
	vec4 before = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	if (VERTEX.z > before.z / before.w - behind_by) {
		discard;
	}
	ivec2 t = ivec2(floor(on));
	float ink = look(t, cell, size).r;
	bool is_line = ink < 0.5;
	if (is_line) {
		ink = max(max(look(t + ivec2(0, 1), cell, size).r, look(t - ivec2(0, 1), cell, size).r), max(look(t + ivec2(1, 0), cell, size).r, look(t - ivec2(1, 0), cell, size).r));
	}
	if (ink < 0.5 || ink > float(foe_inks) + 0.5 || texel_number(vec2(t)) > custom.z / 0.3) {
		discard;
	}
	ALBEDO = color;
	ALPHA = is_line ? line_shows : fill_shows;
}
