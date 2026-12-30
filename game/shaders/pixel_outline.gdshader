// The pixel render's outline pass (Art Direction v1.2; P3-02): a full-screen
// quad PixelView hangs on its camera, read at the internal resolution. A pixel
// whose neighbour is farther by more than the depth threshold is a silhouette
// edge and takes the outline colour; a pixel whose neighbour's normal turns away
// by more than the normal threshold is a crease, brightened toward the crease
// colour only as far as light already reaches it (only Invested light catches
// an edge). Saturated pixels (signal hues: Agony's ember, threat, Honor) keep
// their hue: a crease lifts only ash and bone (spec v1.11 #15).
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float depth_threshold = 1.0;
uniform float normal_threshold = 0.6;
uniform vec3 outline_color : source_color = vec3(0.043, 0.043, 0.055);
uniform vec3 crease_color : source_color = vec3(0.65, 0.62, 0.56);
uniform float crease_strength = 0.5;
// How many metres a square of the surfaces is (the four-kit run, spec v1.56), or
// 0. With it an edge of stone goes in steps as big as those squares, as a
// sprite's does, and the line along it is one square thick.
uniform float square = 0.0;
// The four-kit run where it is dark (P2-56): only what is near one of these
// (its place, and how far it lights) can be seen, in even steps, and what
// shines in a strong color. -1: it isn't dark.
const int MOST_LIGHTS = 16;
uniform vec4 lights[MOST_LIGHTS];
uniform int light_count = -1;
uniform float dark = 0.05;
// Where no light is, stone still has an edge against what is behind it (P2-120):
// a thin line, fainter the farther it is from him, whose light is the first.
uniform vec3 edge_color : source_color = vec3(0.0);
uniform vec2 edge_from_to = vec2(15.0, 90.0);
uniform float edge_least = 0.45;
const float DARK_STEPS = 4.0;
// The most pixels a square's side is taken for, right before the eye.
const int MOST = 10;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float linear_depth(vec2 uv, mat4 inv_projection) {
	float d = texture(depth_tex, uv).r;
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -view.z / view.w;
}

vec3 view_normal(vec2 uv) {
	return normalize(texture(normal_tex, uv).xyz * 2.0 - 1.0);
}

// How far off the next pixel would be if what is here only went on the way it
// came (P2-92). Far ground is seen so flat that one pixel of it is metres from
// the next: that is no edge, and it would turn black there, the sooner the
// bigger the pixels are. Along something flat 1 / depth goes in even steps.
float goes_on(float d, float before) {
	if (square <= 0.0 || before >= d) {
		return d;
	}
	float next = 2.0 / d - 1.0 / before;
	return next > 0.0001 ? 1.0 / next : 10000.0;
}

// How many pixels a square is, that far off.
float block(float d, float per) {
	return clamp(floor(square * per / d + 0.5), 1.0, float(MOST));
}

vec3 in_the_dark(vec3 colour, float edge, vec2 uv, mat4 inv_projection, mat4 inv_view) {
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	vec3 at = (inv_view * vec4(view.xyz / view.w, 1.0)).xyz;
	if (square > 0.0) {
		at = (floor(at / (square * 4.0)) + 0.5) * square * 4.0;
	}
	float seen = 0.0;
	for (int i = 0; i < light_count; i++) {
		float far = distance(at, lights[i].xyz) / max(lights[i].w, 0.01);
		seen = max(seen, 1.0 - smoothstep(0.55, 1.0, far));
	}
	seen = ceil(seen * DARK_STEPS) / DARK_STEPS;
	float top = max(colour.r, max(colour.g, colour.b));
	float strong = top > 0.0 ? (top - min(colour.r, min(colour.g, colour.b))) / top : 0.0;
	seen = max(seen, smoothstep(0.5, 0.65, strong) * smoothstep(0.25, 0.4, top));
	float far_off = smoothstep(edge_from_to.x, edge_from_to.y, distance(at, lights[0].xyz));
	edge *= mix(1.0, edge_least, floor(far_off * DARK_STEPS + 0.5) / DARK_STEPS) * (1.0 - seen) * (1.0 - dark);
	return max(colour * mix(dark, 1.0, seen), edge_color * edge);
}

// Drawn as a card, which has its own line (kit_card.gdshader).
bool is_card(vec2 uv) {
	return texture(normal_tex, uv).a < 0.02 && texture(depth_tex, uv).r > 0.0;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float d = linear_depth(uv, INV_PROJECTION_MATRIX);
	float wide = 1.0;
	bool card = false;
	if (square > 0.0) {
		card = is_card(uv);
		if (card && light_count < 0) {
			discard;
		}
		// Whose square is this? The nearest stone's whose square's middle is on it.
		float per = 0.5 * VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]);
		vec2 on = floor(FRAGCOORD.xy);
		wide = block(d, per);
		vec2 middle = (floor(on / wide) * wide + floor(wide * 0.5) + 0.5) * px;
		float there = linear_depth(middle, INV_PROJECTION_MATRIX);
		vec2 from = uv;
		if (there > d + depth_threshold && !is_card(middle)) {
			from = middle;
			d = there;
		}
		for (float b = 2.0; b <= float(MOST); b += 1.0) {
			middle = (floor(on / b) * b + floor(b * 0.5) + 0.5) * px;
			there = linear_depth(middle, INV_PROJECTION_MATRIX);
			if (there < d - depth_threshold && block(there, per) == b && !is_card(middle)) {
				from = middle;
				d = there;
				wide = b;
			}
		}
		uv = from;
	}
	vec3 base = texture(screen_tex, uv).rgb;
	// The line is found from the middle of the square, so it is whole squares.
	if (wide > 1.0) {
		vec2 middle = (floor(floor(FRAGCOORD.xy) / wide) * wide + floor(wide * 0.5) + 0.5) * px;
		float there = linear_depth(middle, INV_PROJECTION_MATRIX);
		if (abs(there - d) < depth_threshold && !is_card(middle)) {
			uv = middle;
			d = there;
		}
		px *= wide;
	}
	vec3 n = view_normal(uv);
	vec2 offsets[4] = vec2[](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y));
	float farther = 0.0;
	float turn = 0.0;
	float near[4];
	for (int k = 0; k < 4; k++) {
		near[k] = linear_depth(uv + offsets[k], INV_PROJECTION_MATRIX);
	}
	for (int k = 0; k < 4; k++) {
		float dn = near[k];
		farther = max(farther, dn - goes_on(d, near[k ^ 1]));
		if (abs(dn - d) < depth_threshold) {
			turn = max(turn, 1.0 - dot(n, view_normal(uv + offsets[k])));
		}
	}
	vec3 colour = base;
	float edge = 0.0;
	if (farther > depth_threshold) {
		colour = outline_color;
		edge = 1.0;
	} else if (turn > normal_threshold) {
		float lit = smoothstep(0.02, 0.25, dot(base, vec3(0.299, 0.587, 0.114)));
		float top = max(base.r, max(base.g, base.b));
		float saturation = top > 0.0 ? (top - min(base.r, min(base.g, base.b))) / top : 0.0;
		edge = 0.4;
		colour = mix(base, crease_color, crease_strength * lit * (1.0 - smoothstep(0.3, 0.6, saturation)));
	}
	if (card) {
		// Somebody on a card has his own line: only the dark is over him.
		uv = SCREEN_UV;
		colour = texture(screen_tex, uv).rgb;
		edge = 0.0;
	}
	if (light_count >= 0) {
		colour = in_the_dark(colour, edge, uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	}
	ALBEDO = colour;
	ALPHA = 1.0;
}
