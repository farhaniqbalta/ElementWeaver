// Opaque stylised water: deep azure interior, teal/aqua thin parts, broad highlights, torn foam.
// UV.x runs along the flow, UV.y across it. COLOR.r = foam weight, COLOR.g = thinness (aqua).
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "water_skin.gdshaderinc"

void vertex() {
	at = VERTEX;
	float lump = fbm(vec3(VERTEX.x * 2.3 - flow * 0.16, VERTEX.y * 3.0, VERTEX.z * 2.3)) - 0.5;
	VERTEX += NORMAL * lump * churn * 2.0 * (1.0 - COLOR.b);
	n_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
