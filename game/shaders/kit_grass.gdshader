// What grows on Roshar, as he remembers it (spec v1.72): blades that go into
// the ground when somebody comes near or the storm is over them, and come out again.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

#include "res://shaders/braize_light.gdshaderinc"
#include "res://shaders/kit_place.gdshaderinc"

uniform vec3 color : source_color = vec3(0.13, 0.18, 0.05);
// They pull in this near him (m).
uniform float shy = 3.2;

varying vec3 stands;
varying float tone;
varying float high;

void vertex() {
	stands = MODEL_MATRIX[3].xyz;
	tone = COLOR.r;
	high = VERTEX.y;
	float near = smoothstep(shy * 0.55, shy, distance(stands.xz, kit_him.xz) + max(kit_him.y - 1.5, 0.0));
	float in_it = smoothstep(kit_storm.x - 14.0, kit_storm.x - 9.0, stands.x) * kit_storm.y;
	float out_of_it = near * (1.0 - in_it);
	VERTEX.y = VERTEX.y * out_of_it - (1.0 - out_of_it) * 0.06;
	VERTEX.x += high * high * 0.35 * (0.6 + 0.4 * sin(TIME * 1.7 + stands.x * 0.6 + stands.z * 0.35)) * -1.0;
}

void fragment() {
	// No line round a blade: the outline pass leaves out what has none of it.
	ROUGHNESS = 0.0;
	vec3 c = to_screen(color) * (0.6 + 0.4 * tone) * (0.62 + 0.42 * high);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = to_light(c) * kit_daylight(stands);
	EMISSION = to_light(kit_by_day(c, stands, vec3(0.0, 1.0, 0.0)));
}
