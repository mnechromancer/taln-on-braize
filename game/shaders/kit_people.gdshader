// People at the landing (KitFerry, spec v1.72): a cloak in their own color and
// a head, a little unquiet, each at another time.
shader_type spatial;
render_mode unshaded;

#include "res://shaders/kit_place.gdshaderinc"

uniform vec3 skin : source_color = vec3(0.13, 0.055, 0.03);

varying vec3 world_pos;
varying vec3 facing;
varying float head;

void vertex() {
	float own = float(INSTANCE_ID) * 1.7;
	float step_now = floor(TIME * 6.0) / 6.0;
	VERTEX.y += max(0.0, sin(step_now * 2.2 + own)) * 0.05;
	VERTEX.x += sin(step_now * 1.1 + own * 2.0) * 0.05 * VERTEX.y;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	head = UV.x;
}

void fragment() {
	// Between the two: what they carry, and what they have on their heads.
	vec3 c = to_screen(head > 0.75 ? skin * 1.5 : (head > 0.25 ? COLOR.rgb * 0.4 : COLOR.rgb));
	c *= 0.8 + 0.25 * step(0.9, world_pos.y);
	c = kit_by_day(c, world_pos, facing) * 1.5 + c * 0.12;
	ALBEDO = to_light(floor(c * 24.0 + 0.5) / 24.0);
	ROUGHNESS = 1.0;
}
