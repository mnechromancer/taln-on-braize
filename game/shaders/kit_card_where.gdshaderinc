// Where a figure's card stands and which picture is on it (spec v1.58): for the
// card itself (kit_card) and for what shows of it through a wall of his (kit_card_behind).

// 256 by 256 a layer. R: the number of its ink, 0 nothing. G, B: which way it
// faces, along the card's right and up. A: how far forward in steps of 3 cm, 128 the card itself.
uniform sampler2DArray pictures : filter_nearest, repeat_disable;
// Metres to a texel of the finest pictures, and to a step forward.
uniform float grain = 0.03;
// One of his army, or of the people on Roshar, this near the eye (as at 60 degrees: farther off through the
// sight) is only his line, so he stands in nobody's aim. 0: never.
uniform float see_through = 0.0;
// The same in heights of his, for a giant: he fills the picture from farther off.
uniform float see_through_high = 0.0;
// So many heights of his from the eye not even his line is left: it would be steps right across the picture.
uniform float line_gone = 0.0;
// Taln this near the eye isn't drawn at all: the camera goes through him on its way into the sight.
uniform float him_gone = 0.0;
// Over so many metres they go texel by texel: half of somebody is only noise.
uniform float thins_over = 0.4;
// The pictures are drawn from heights this many degrees apart.
uniform float lift_step = 15.0;

varying vec2 on;
varying flat vec3 cell;
varying flat vec2 size;
varying flat vec3 corner;
varying flat vec3 right;
varying flat vec3 upward;
varying flat vec3 toward;
varying flat float big;
varying flat float deep;
varying flat vec4 custom;
varying flat float clear;
varying flat float gone;
varying flat float him;
// Sine and cosine of how much steeper the camera looks than the picture was drawn from.
varying flat vec2 leans_in;
// The picture's lower edge over his feet, in metres.
varying flat float above;

void vertex() {
	// Which picture: its corner and layer, how big it is, where that corner is from the feet, in texels.
	vec4 told = floor(COLOR + 0.5);
	cell = vec3(mod(told.r, 256.0), floor(told.r / 256.0), mod(told.b, 4096.0));
	size = vec2(mod(told.g, 256.0), floor(told.g / 256.0));
	vec2 from = vec2(mod(told.a, 256.0), floor(told.a / 256.0)) - 128.0;
	deep = grain * length(MODEL_MATRIX[0].xyz);
	big = deep * exp2(floor(told.b / 4096.0));
	custom = INSTANCE_CUSTOM;
	right = INV_VIEW_MATRIX[0].xyz;
	upward = INV_VIEW_MATRIX[1].xyz;
	toward = INV_VIEW_MATRIX[2].xyz;
	corner = MODEL_MATRIX[3].xyz + (right * from.x + upward * from.y) * big;
	float off = distance(corner + (right * size.x + upward * size.y) * big * 0.5, CAMERA_POSITION_WORLD) * 1.732 / abs(PROJECTION_MATRIX[1][1]);
	float high = size.y * big;
	float from_here = see_through > 0.0 ? max(see_through, see_through_high * high) : 0.0;
	clear = CAMERA_POSITION_WORLD.y < 0.0 ? 0.0 : clamp((from_here - off) / thins_over, 0.0, 1.0);
	gone = clear * clamp((line_gone * high - off) / thins_over, 0.0, 1.0);
	him = clamp((him_gone - off) / thins_over, 0.0, 1.0);
	// The picture is drawn from where the eye is, the card faces the way the camera looks. Right before it that is a
	// long way round: without this the head of whoever stands 1 m off would be behind the eye.
	vec3 eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	float tall = (size.y + from.y) * big;
	float flat_off = max(length(eye.xz), 0.01);
	float lift = atan(eye.y - tall * 0.5, flat_off);
	lift = atan(eye.y - tall * 0.5 / max(cos(lift), 0.4), flat_off);
	float drawn_from = radians(clamp(round(degrees(lift) / lift_step), -floor(80.0 / lift_step), floor(80.0 / lift_step)) * lift_step);
	float steeper = asin(clamp(toward.y, -1.0, 1.0)) - drawn_from;
	leans_in = vec2(sin(steeper), cos(steeper));
	above = from.y * big;
	// A texel more on every side, for the line.
	on = (VERTEX.xy + 0.5) * (size + 2.0) - 1.0;
	VERTEX = (VIEW_MATRIX * vec4(corner + (right * on.x + upward * on.y) * big, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// The texel's four numbers, 0 to 255; nothing past the picture's edge.
vec4 look(ivec2 t, vec3 of, vec2 most) {
	if (t.x < 0 || t.y < 0 || t.x >= int(most.x) || t.y >= int(most.y)) {
		return vec4(0.0);
	}
	return floor(texelFetch(pictures, ivec3(ivec2(of.xy) + t, int(of.z)), 0) * 255.0 + 0.5);
}
