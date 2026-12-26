// One blow on the ground, drawn into KitMarks' picture (spec v1.56). MODULATE:
// how far it opens the ground, its splits, how much is Taln's light, and a number of its own.
shader_type texture_blit;
render_mode blend_add;

uniform sampler2D source_texture0 : hint_blit_source0;

float jag(float n) {
	return fract(sin(n * 91.17) * 43758.5453);
}

void blit() {
	vec2 from = (UV - vec2(0.5)) * 2.0;
	float off = length(from);
	float open = pow(clamp(1.0 - off, 0.0, 1.0), 0.8);
	// Seven splits out from the middle, each as long and as crooked as it likes.
	float around = atan(from.y, from.x) / TAU + 0.5;
	float split = 0.0;
	for (int i = 0; i < 7; i++) {
		float n = float(i) + MODULATE.a * 37.0;
		float bend = (jag(n + floor(off * 5.0)) - 0.5) * 0.05 * fract(off * 5.0) + (jag(n + 3.0) - 0.5) * 0.1;
		float away = abs(fract(around - float(i) / 7.0 + bend + 0.5) - 0.5) * TAU * off;
		float reach = 0.45 + 0.5 * jag(n + 7.0);
		split = max(split, (1.0 - smoothstep(0.008, 0.03, away)) * step(off, reach) * (1.0 - off / reach * 0.6));
	}
	COLOR0 = vec4(open * MODULATE.r, split * MODULATE.g, open * MODULATE.b, 0.0);
}
