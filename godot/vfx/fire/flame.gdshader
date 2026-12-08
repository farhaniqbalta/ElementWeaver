// Fire 15 flame density pass: additive tongues drawn into the offscreen flame buffer.
// R = flame density, G = density * heat. composite.gdshader turns the sum into colour.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
#include "res://vfx/fire/tongue.gdshaderinc"

uniform float gain = 0.05;

void vertex() {
	cust = INSTANCE_CUSTOM;
	opacity = COLOR.a;
	tongue_vertex(MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, VERTEX, POSITION);
}

void fragment() {
	float d = tongue_density(UV, TIME, cust.r, cust.b) * opacity * gain;
	ALBEDO = vec3(d, d * cust.g, 0.0);
	ALPHA = 1.0;
}
