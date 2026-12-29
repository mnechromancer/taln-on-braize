// Where nobody may be when the nine stones that go round a Fortress close in or
// fly out (P2-91), in the ground's own squares like a sign of theirs (kit_ring):
// a ring of dark ground with an edge to each side, and teeth that point the way
// the stones will go. The card covers it and a bit more.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(0.0);
// Its middle (x, z), and from how far to how far out.
uniform vec2 middle;
uniform vec2 zone = vec2(0.0, 1.0);
// How much of the warning is over: it fills that far, the way the stones go.
uniform float share : hint_range(0.0, 1.0) = 0.0;
uniform bool goes_in = false;
uniform float thick = 0.34;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_pos.xz;
	float square = 0.0;
	if (kit_texel > 0.0) {
		vec2 side;
		vec2 texel;
		at += to_texel(at, side, texel);
		square = max(side.x, side.y);
	}
	vec2 off = at - middle;
	float r = length(off);
	if (r > zone.y || r < zone.x) {
		discard;
	}
	float line = max(thick, square);
	// Eighteen teeth on the edge the stones come from, that grow as it fills.
	float ninth = atan(off.x, off.y) / 6.28318 * 18.0;
	float aside = abs(fract(ninth) * 2.0 - 1.0);
	float deep = zone.y - zone.x;
	float gone = goes_in ? zone.y - r : r - zone.x;
	float tooth = max(0.0, 1.0 - aside * 1.5) * (1.0 + share * (deep - 1.6));
	bool edge = r > zone.y - line || (zone.x > 0.1 && r < zone.x + line);
	if (edge || gone < line + tooth) {
		ALBEDO = color.rgb;
		ALPHA = color.a * (edge ? 1.0 : 0.85);
	} else {
		bool full = gone < deep * share;
		ALBEDO = mix(dark.rgb, color.rgb, full ? 0.25 : 0.0);
		ALPHA = dark.a * (full ? 0.8 : 0.55);
	}
}
