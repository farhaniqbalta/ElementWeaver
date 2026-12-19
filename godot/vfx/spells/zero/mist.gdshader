// Ice 01 · cold mist, Fire 24's smoke.gdshader (Fire 14's) with a pale blue tint: soft alpha-blended puffs in the
// tongue shape. The clock is set per tick so any tick can be seeked; frozen puffs keep their shape because their
// `life` (CUSTOM.r) stops with them.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fire/tongue.gdshaderinc" // game: the game's copy (only its header comment differs)
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform float clock = 0.0; // seconds
uniform vec3 tint = vec3(0.78, 0.9, 1.0);
uniform float strength = 0.4;

void vertex() {
	cust = INSTANCE_CUSTOM;
	opacity = COLOR.a;
	tongue_vertex(MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, VERTEX, POSITION);
}

void fragment() {
	// cust.g is the puff's own clock (it stops while it is frozen)
	float d = tongue_density(UV, cust.g * 0.5, cust.r, cust.b + 0.37);
	ALBEDO = to_linear(tint) * (0.75 + 0.4 * d); // game: the lab's sRGB tint, for the Mobile renderer
	ALPHA = d * opacity * strength;
	if (ALPHA < 0.004) discard;
}
