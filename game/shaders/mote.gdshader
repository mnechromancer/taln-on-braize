shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Investiture mote (spec §2.3), drawn as a pixel sprite (P3-04): the Honor-hue
// mote sheet (art/pixel/mote), billboarded at exactly one sprite pixel per
// internal pixel and snapped to the pixel grid, so it stays crisp at any zoom.
// Emissive only (no lights, spec §12). The mesh is a 1x1 quad. Per-instance
// custom data from MoteServer: x = phase, y = fade (1 while it waits or flies,
// falling to 0 as it sinks into the ground).

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
// The sheet's layout and timing, from its JSON (game/art/sprites/mote.json;
// the P3-04 checks hold the two equal).
uniform int frames = 4;
uniform vec2 frame_px = vec2(8.0);
uniform float fps = 8.0;
uniform float bob_height = 0.04;
uniform float bob_speed = 3.0;

varying float fade;
varying float frame;

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	fade = INSTANCE_CUSTOM.y;
	// Motes twinkle out of step with each other.
	frame = mod(floor(TIME * fps + phase * float(frames)), float(frames));
	vec4 view = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	view.y += sin(TIME * bob_speed + phase) * bob_height;
	vec4 clip = PROJECTION_MATRIX * view;
	// Which way clip-space y runs on screen here (render targets can flip it):
	// the sprite's up is the view's up.
	vec4 above = PROJECTION_MATRIX * (view + vec4(0.0, 1.0, 0.0, 0.0));
	vec2 dir = vec2(1.0, sign(above.y / above.w - clip.y / clip.w));
	// The sprite's corner on the pixel grid, then the quad spread by whole pixels.
	vec2 px = (clip.xy / clip.w * 0.5 + 0.5) * VIEWPORT_SIZE;
	px = floor(px - frame_px * 0.5 * dir + 0.5) + (VERTEX.xy + 0.5) * frame_px * dir;
	clip.xy = (px / VIEWPORT_SIZE * 2.0 - 1.0) * clip.w;
	POSITION = clip;
}

void fragment() {
	vec2 uv = vec2((frame + UV.x) / float(frames), UV.y);
	vec4 texel = texture(sheet, uv);
	ALBEDO = texel.rgb;
	// The sheet's pixels are on or off; the fade dithers them out (opaque pass).
	ALPHA = texel.a * clamp(fade, 0.0, 1.0);
	ALPHA_HASH_SCALE = 1.0;
}
