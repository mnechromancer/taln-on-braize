// A blow at him: red from the edges of the screen inward, in the picture's own
// squares, and nothing over the middle, where he stands (P2-109).
shader_type canvas_item;

uniform vec4 color : source_color = vec4(1.0, 0.2, 0.25, 1.0);
// 0 nothing, 1 as far in as it comes.
uniform float much = 0.0;
// The screen, and how wide a square is on it.
uniform vec2 screen = vec2(1280.0, 720.0);
uniform float square = 4.0;
// Where it begins and where all of it is there: 0 the middle, 1 the edges.
uniform float from = 0.74;
uniform float to = 1.12;
uniform float most = 0.62;

void fragment() {
	vec2 at = (floor(UV * screen / square) + 0.5) * square / screen * 2.0 - 1.0;
	// Rounder than the screen, straighter than a circle.
	at *= at;
	float out_by = pow(at.x * at.x + at.y * at.y, 0.25);
	float there = smoothstep(from, to, out_by) * much;
	// In steps, as everything in the picture is.
	COLOR = vec4(color.rgb, floor(there * 14.0 + 0.5) / 14.0 * most);
}
