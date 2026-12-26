// Invested light the pixel way (Art Direction v1.2; P3-02), shared by the
// environment (braize_flat) and Taln's body (taln_body): Lambert light that
// falls off in a few hard steps, with a 4x4 ordered (Bayer) dither at the band
// edges. FRAGCOORD is an internal pixel, so the dither is too. The step count
// and dither are global uniforms PixelView sets from RenderTuning; at their
// project defaults (0) the light is plain Lambert.

global uniform int braize_light_steps;
global uniform float braize_dither;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float bayer4(vec2 frag) {
	ivec2 i = ivec2(mod(floor(frag), 4.0));
	return (BAYER[i.y * 4 + i.x] + 0.5) / 16.0;
}

// A shader with a light() of its own defines OWN_LIGHT first.
#ifndef OWN_LIGHT
void light() {
	float i = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (braize_light_steps > 0) {
		float steps = float(braize_light_steps);
		float t = (bayer4(FRAGCOORD.xy) - 0.5) * braize_dither;
		i = clamp(floor(i * steps + 0.5 + t) / steps, 0.0, 1.0);
	}
	DIFFUSE_LIGHT += i * LIGHT_COLOR / PI;
}
#endif
