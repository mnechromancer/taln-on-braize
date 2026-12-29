// The ring something of theirs is in under the ground, before it comes up and
// closes (P2-86), in the ground's own squares like a sign of theirs (kit_ring):
// dark inside, nine teeth that point in, and nine arrows that go to the middle
// once it stays where it is. The card covers it and a bit more.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/kit_pixels.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(0.0);
// Its middle (x, z) and how wide it is.
uniform vec2 middle;
uniform float wide = 1.0;
// How much of the warning is over: it fills that far, from the edge in. 0: it still goes.
uniform float share : hint_range(0.0, 1.0) = 0.0;
uniform float thick = 0.34;
uniform float pace = 5.0;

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
	if (r > wide) {
		discard;
	}
	float line = max(thick, square);
	// Which of the nine it lies before, and how far to its side, 0 to 1.
	float ninth = atan(off.x, off.y) / 6.28318 * 9.0;
	float aside = abs(fract(ninth) * 2.0 - 1.0);
	float tooth = max(0.0, 1.0 - aside * 1.9) * (1.1 + share * (wide - 2.2));
	bool stays = share > 0.0;
	bool full = stays && r > wide * (1.0 - share);
	if (r > wide - line || r > wide - line - tooth) {
		ALBEDO = color.rgb;
		ALPHA = color.a * (r > wide - line ? 1.0 : (stays ? 0.9 : 0.7));
	} else if (!stays && fract((r + TIME * pace) / 1.7) < max(0.2, square / 1.7) && aside > 0.55) {
		// It goes: what is inside runs in toward its middle.
		ALBEDO = color.rgb;
		ALPHA = color.a * 0.3;
	} else {
		ALBEDO = mix(dark.rgb, color.rgb, full ? 0.25 : 0.0);
		ALPHA = dark.a * (full ? 0.8 : 0.55);
	}
}
