// Taln's body drawn the pixel way (P3-04). Like braize_flat: an unlit base
// colour (shown as emission) with stepped, dithered Invested light added on
// top; TalnModel sets base and albedo per surface from the model's palette
// materials. On top, Agony's ember (Art Direction, VFX: the Agony table), only
// where the model's Ember mask (vertex colour COLOR_0,
// art/blender/taln/README.md) says the current stage reaches:
//   (1,0,0) joint seams      from stage 1 (25%)
//   (0,1,0) spreading cracks from stage 2 (50%)
//   (0,0,1) bright cracks    from stage 3 (75%)
//   (0,0,0) all other armour from stage 4 (100%: the full-body glow), toward
//           ember_body_color by ember_full_share
//   (1,1,1) never (the vessel, the visor)
// The ember replaces the base rather than adding to it: ember_energy (0-1) is
// how far a reached pixel has turned to the ember colour, so a crack at full
// energy is exactly the palette's Agony hue and never clips to a pale yellow
// (spec v1.11 #15). Reached pixels take no light, so lighting can't wash them.
// The ember is per instance: AgonyBody sets it on the Body every frame.
// Emissive only, no lights (spec §12).
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/braize_light.gdshaderinc"

uniform vec3 base : source_color = vec3(0.0);
uniform vec3 albedo : source_color = vec3(0.0);

instance uniform int ember_stage = 0;
instance uniform vec3 ember_color : source_color = vec3(0.0);
instance uniform float ember_energy = 0.0;
// The 100% glow on plain armour: the colour it turns toward and how far, kept
// below the cracks so they still read brightest.
instance uniform vec3 ember_body_color : source_color = vec3(0.0);
instance uniform float ember_full_share = 0.0;

float reach(vec3 m) {
	if (m.r > 0.5 && m.g > 0.5 && m.b > 0.5) {
		return 0.0;
	}
	if (m.r > 0.5) {
		return step(1.0, float(ember_stage));
	}
	if (m.g > 0.5) {
		return step(2.0, float(ember_stage));
	}
	if (m.b > 0.5) {
		return step(3.0, float(ember_stage));
	}
	return step(4.0, float(ember_stage));
}

void fragment() {
	vec3 m = COLOR.rgb;
	float e = clamp(ember_energy, 0.0, 1.0) * reach(m);
	bool plain = m.r < 0.5 && m.g < 0.5 && m.b < 0.5;
	vec3 hue = plain ? ember_body_color : ember_color;
	if (plain) {
		e *= ember_full_share;
	}
	ALBEDO = albedo * (1.0 - e);
	ROUGHNESS = 1.0;
	EMISSION = mix(base, hue, e);
}
