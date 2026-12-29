// The rain behind a storm on the four-kit run (Eleven Years, spec v1.74): thin
// drops that stay where they are in the world and come round again as he walks,
// and the rings where they land. It falls only where the storm has been.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;

#include "res://shaders/kit_place.gdshaderinc"

uniform vec3 color : source_color = vec3(0.8, 0.88, 0.94);
// How far round the eye it falls, how high it starts and how fast it comes down, in metres.
uniform vec3 room = vec3(18.0, 9.0, 21.0);
uniform vec2 drop = vec2(0.03, 0.8);
uniform float wind = 3.0;
uniform float thick = 0.42;
// The rings on the ground, not the drops.
uniform bool lands = false;

varying float shown;

float drop_number(float of, float which) {
	return fract(sin(of * 12.9898 + which * 78.233) * 43758.5453);
}

void vertex() {
	float me = float(INSTANCE_ID);
	float falls = room.y / room.z;
	float turn = TIME / falls + drop_number(me, 3.0);
	float along = fract(turn);
	// Another place every time it comes down.
	vec2 at = vec2(drop_number(me, 1.0 + floor(mod(turn, 64.0)) * 7.0), drop_number(me, 2.0 + floor(mod(turn, 64.0)) * 5.0)) * room.x * 2.0;
	vec2 eye = CAMERA_POSITION_WORLD.xz;
	at += floor((eye - at) / (room.x * 2.0) + 0.5) * room.x * 2.0;
	vec3 to_side = INV_VIEW_MATRIX[0].xyz;
	vec3 world;
	if (lands) {
		// Out in a ring of a texel, for a quarter of the way down.
		float big = 0.05 + 0.16 * fract(along * 4.0);
		world = vec3(at.x + VERTEX.x * big, 0.05, at.y + VERTEX.y * big);
		shown = step(along, 0.25) * (1.0 - along * 4.0);
	} else {
		vec3 down = normalize(vec3(wind, room.z, 0.0));
		world = vec3(at.x, room.y * (1.0 - along), at.y) + down * (VERTEX.y + 0.5) * drop.y + to_side * VERTEX.x * drop.x;
		world.x += wind * falls * (1.0 - along);
		shown = 1.0;
	}
	shown *= step(kit_storm.x, at.x) * step(drop_number(me, 4.0), kit_storm.z) * step(0.0, CAMERA_POSITION_WORLD.y);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (shown <= 0.0 || (lands && max(abs(UV.x - 0.5), abs(UV.y - 0.5)) < 0.3)) {
		discard;
	}
	ALBEDO = to_light(color);
	// None right in front of the eye.
	ALPHA = thick * shown * smoothstep(2.5, 6.0, length(VERTEX));
}
