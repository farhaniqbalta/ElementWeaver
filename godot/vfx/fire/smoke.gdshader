// Fire 15 smoke: soft alpha-blended brown haze in the tongue shape, rising from dying flames.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fire/tongue.gdshaderinc"

uniform vec3 tint = vec3(0.11, 0.08, 0.07);
uniform float strength = 0.35;

void vertex() {
	cust = INSTANCE_CUSTOM;
	opacity = COLOR.a;
	tongue_vertex(MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, VERTEX, POSITION);
}

void fragment() {
	float d = tongue_density(UV, TIME * 0.5, cust.r, cust.b + 0.37);
	ALBEDO = tint * (0.7 + 0.6 * d);
	ALPHA = d * opacity * strength;
	if (ALPHA < 0.004) discard;
}
