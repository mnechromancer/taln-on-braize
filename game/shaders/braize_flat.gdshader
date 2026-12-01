// Braize's environment surfaces, drawn as pixel art (Art Direction v1.2; P3-02).
// Unlit, a surface shows its base palette colour (ground base: the ash Braize is
// made of); Invested light adds its lit colour (ground mid) on top, so lit faces
// climb the palette instead of the world going black. The light falls off in a few hard steps with a 4x4 ordered
// dither at the band edges (FRAGCOORD is an internal pixel, so the dither is too);
// and, on the ground, the Well glowing up through a world-space net of cracks.
// The step, dither and seam values are global uniforms PixelView sets from
// RenderTuning; at their project defaults (0) the light is plain Lambert and
// there are no seams.
shader_type spatial;
render_mode specular_disabled;

global uniform int braize_light_steps;
global uniform float braize_dither;
global uniform vec4 braize_seam_color;
global uniform float braize_seam_cell;
global uniform float braize_seam_width;
global uniform float braize_seam_share;
global uniform float braize_seam_glow;

// The unlit colour (shown as emission, so fog still swallows it with distance)
// and the colour light adds.
uniform vec3 base : source_color = vec3(0.16, 0.16, 0.15);
uniform vec3 albedo : source_color = vec3(0.35, 0.34, 0.31);
// Only the ground cracks.
uniform bool seams = false;

varying vec3 world_pos;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float bayer4(vec2 frag) {
	ivec2 i = ivec2(mod(floor(frag), 4.0));
	return (BAYER[i.y * 4 + i.x] + 0.5) / 16.0;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float hash1(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Distance (in cells) to the nearest Voronoi edge, and a hash of the two cells it
// parts, so a share of edges can be lit (after Inigo Quilez's edge distance).
vec2 voronoi_edge(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
			}
		}
	}
	md = 8.0;
	vec2 other = n + mg;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			if (dot(mr - r, mr - r) > 0.00001) {
				float e = dot(0.5 * (mr + r), normalize(r - mr));
				if (e < md) {
					md = e;
					other = n + g;
				}
			}
		}
	}
	return vec2(md, hash1(n + mg + other));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = albedo;
	ROUGHNESS = 1.0;
	EMISSION = base;
	if (seams && braize_seam_glow > 0.0 && braize_seam_cell > 0.0) {
		vec2 e = voronoi_edge(world_pos.xz / braize_seam_cell);
		float lit = step(e.y, braize_seam_share) * step(e.x * braize_seam_cell, braize_seam_width * 0.5);
		EMISSION += braize_seam_color.rgb * braize_seam_glow * lit;
	}
}

void light() {
	float i = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (braize_light_steps > 0) {
		float steps = float(braize_light_steps);
		float t = (bayer4(FRAGCOORD.xy) - 0.5) * braize_dither;
		i = clamp(floor(i * steps + 0.5 + t) / steps, 0.0, 1.0);
	}
	DIFFUSE_LIGHT += i * LIGHT_COLOR / PI;
}
