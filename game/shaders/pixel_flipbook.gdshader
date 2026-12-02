shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A one-shot pixel flipbook in the world (P3-04): a frame of a sprite sheet,
// billboarded at exactly one sprite pixel per internal pixel and snapped to
// the pixel grid. The mesh is a 1x1 quad; the node's origin is the sheet's
// anchor (anchor (0.5, 0) = bottom centre, on the ground). PixelFlipbook
// steps the frame. Unlit: dust and sparks show their palette colour.

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform int frames = 1;
uniform vec2 frame_px = vec2(8.0);
uniform vec2 anchor = vec2(0.5, 0.0);
uniform int frame_index = 0;
// The whole sprite sits at its anchor's depth; anchored on the ground, the
// ground around it would bury it. This pulls it this far toward the camera
// (metres), about the height of what it shows.
uniform float depth_lift = 1.0;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	view.z += depth_lift;
	vec4 clip = PROJECTION_MATRIX * view;
	// Which way clip-space y runs on screen here (render targets can flip it):
	// the sprite's up is the view's up.
	vec4 above = PROJECTION_MATRIX * (view + vec4(0.0, 1.0, 0.0, 0.0));
	vec2 dir = vec2(1.0, sign(above.y / above.w - clip.y / clip.w));
	vec2 px = (clip.xy / clip.w * 0.5 + 0.5) * VIEWPORT_SIZE;
	px = floor(px - frame_px * anchor * dir + 0.5) + (VERTEX.xy + 0.5) * frame_px * dir;
	clip.xy = (px / VIEWPORT_SIZE * 2.0 - 1.0) * clip.w;
	POSITION = clip;
}

void fragment() {
	vec4 texel = texture(sheet, vec2((float(frame_index) + UV.x) / float(frames), UV.y));
	ALBEDO = texel.rgb;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
