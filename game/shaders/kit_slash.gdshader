// The way of a blow in front of him on the four-kit run (P2-175): one crescent that
// follows his fist, white where the fist is, broad in the middle, gone from its
// beginning on. Cut into the ground's squares, as everything in the air is.
// UV: x along the blow, 0 where it begins, y from the inside out.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://shaders/kit_place.gdshaderinc"
#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
// How far along the fist is, and from where on it is still there: 0 to 1 each.
uniform float head = 1.0;
uniform float tail = 0.0;

// Metres along its outer edge and across it.
uniform vec2 size = vec2(8.0, 2.0);

// Metres it is drawn nearer the eye than it is: those it strikes stand in it.
uniform float pull = 1.4;

void vertex() {
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at *= 1.0 - min(pull / max(length(at), 0.1), 0.5);
	VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec2 on = UV * size;
	vec2 side = vec2(0.02);
	vec2 texel = floor(on / side);
	if (kit_texel > 0.0) {
		on += to_texel(on, side, texel);
	}
	float along = on.x / size.x;
	float out_by = on.y / size.y;
	float wide = sin(3.1416 * clamp(along, 0.02, 0.98));
	wide *= clamp((along - tail) / max(head - tail, 0.001), 0.0, 1.0);
	float in_by = 1.0 - out_by;
	if (along > head || along < tail || in_by > 0.12 + 0.88 * wide || out_by < 0.0 || out_by > 1.0) {
		discard;
	}
	// It comes apart into strokes along its way toward the inside and toward its beginning.
	float stroke = texel_number(vec2(floor(texel.x / 7.0) + 17.0, texel.y));
	float whole = 1.25 - in_by / (0.12 + 0.88 * wide) - 0.7 * (1.0 - (along - tail) / max(head - tail, 0.001));
	if (stroke > whole) {
		discard;
	}
	float hot = (along - tail) / max(head - tail, 0.001);
	vec3 shown = in_by < 0.34 * wide * hot + 0.03 ? to_screen(core) : to_screen(color);
	ALBEDO = to_light(shown * (hot > 0.35 ? 1.0 : 0.72));
}
