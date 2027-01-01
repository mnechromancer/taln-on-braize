// How a figure drawn on a card stands in the four-kit run's light (spec v1.58).
// The same light as its stone (kit_stone): out of the cracks, red near Braize's
// own, Taln's where he struck the ground, in the same steps. So a figure and the
// stone beside it look drawn by one hand. Needs kit_place and kit_pixels.

uniform vec3 card_ember : source_color = vec3(1.0, 0.42, 0.12);
// The disease's colour on whoever has it, and a commander's in their eyes, as they show on the screen.
uniform vec3 card_blight = vec3(0.62, 0.79, 0.32);
uniform vec3 card_buff = vec3(1.0, 0.77, 0.42);
// The line round a figure, one texel, as round a stone.
uniform vec3 card_line : source_color = vec3(0.043, 0.043, 0.055);
// Whose a figure is (P2-48), by the number of its ink: up to foe_inks theirs, up
// to army_inks one of his army, after that Taln. Each side has a line of its own.
uniform int foe_inks = 0;
uniform int army_inks = 0;
uniform vec3 foe_line : source_color = vec3(0.043, 0.043, 0.055);
uniform vec3 army_line : source_color = vec3(0.043, 0.043, 0.055);
// A blow makes somebody white. Whoever is more than x metres high less so, and from y metres on only by z:
// right before the eye he would be a white wall.
uniform vec3 flash_big = vec3(100.0, 101.0, 1.0);
// And as much of it as the player wants (PlaySettings.flashes).
global uniform float kit_flash;
// How bright a figure is by itself, and how much of the light from below it takes.
uniform float card_lift = 0.58;
uniform float card_rise = 0.75;
// The light at its lower and outer edges.
uniform float card_rim = 0.7;

vec3 card_flash(vec3 shown, float how, float tall) {
	return mix(shown, vec3(1.0, 0.95, 0.88), how * kit_flash * mix(1.0, flash_big.z, smoothstep(flash_big.x, flash_big.y, tall)));
}

// c: its own colour as it shows on the screen. at, facing: in the world. edge:
// how much of the texel looks out past the figure, 0 to 1.
vec3 card_shown(vec3 c, vec3 at, vec3 facing, float edge, bool under) {
	vec3 struck = kit_struck(at.xz);
	vec3 seep = mix(kit_seep_at(at.xz), to_screen(card_ember), struck.b * 0.7);
	if (under) {
		return c * (0.3 + 0.3 * max(-facing.y, 0.0) + 0.12 * abs(facing.x));
	}
	if (kit_day > 0.5) {
		return kit_by_day(c, at, facing) * 1.15 + mix(vec3(0.0), to_screen(card_ember) * 0.35, struck.b) + c * 0.18 * edge;
	}
	float foot = kit_foot(at, kit_open(at.xz) + struck.r * 1.4);
	float top = smoothstep(0.5, 0.9, facing.y);
	vec3 shown = c * (card_lift + 0.12 * facing.x + 0.24 * top);
	// Its own colour takes the light too, or everybody turns the ground's gray.
	shown += kit_rises(seep, foot, facing, card_rise) * mix(vec3(0.55), c * 1.5, 0.6);
	return shown + (seep * 0.6 + c * 0.4) * edge * card_rim * (0.4 + 0.6 * min(foot, 1.0));
}

// In steps, as the stone's: a figure's own shapes are drawn already, so no chips.
vec3 card_steps(vec3 c) {
	if (kit_texel <= 0.0) {
		return c;
	}
	float top = max(c.r, max(c.g, c.b));
	return c * floor(top * kit_shades + 0.5) / (kit_shades * max(top, 0.001));
}

vec3 card_line_of(float ink) {
	return ink < float(foe_inks) + 0.5 ? foe_line : (ink < float(army_inks) + 0.5 ? army_line : card_line);
}
