// The sky on the four-kit run (spec v1.56): black at all times (Art Direction:
// nothing ambient), with a little of the ground's cold light at its edge.
shader_type sky;

uniform vec3 night : source_color = vec3(0.043, 0.043, 0.055);
uniform vec3 low : source_color = vec3(0.1, 0.11, 0.14);

void sky() {
	COLOR = mix(low, night, smoothstep(0.0, 0.22, abs(EYEDIR.y)));
}
