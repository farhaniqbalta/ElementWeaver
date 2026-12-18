// Water 20's splash crown (lab combo_fx.gd _draw_crown) on the GPU: a fixed grid (UV.x round, UV.y 0 foot .. 1 rim)
// raised here, centred on the landing, in the shot's frame (+X the way it flew). The approved Water 08 skin.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://vfx/water/water_skin.gdshaderinc"

uniform float age = 0.0; // ticks since the landing
uniform float big = 1.0;

float out3(float x) {
	float k = clamp(x, 0.0, 1.0);
	return 1.0 - pow(1.0 - k, 3.0);
}

void vertex() {
	float v = UV.y;
	float ang = UV.x * 6.28318;
	float k = clamp((age - 6.0) / (24.0 * sqrt(big)), 0.0, 1.0);
	float h = 0.46 * big * out3(age / 5.0) * (1.0 - k * k);
	float foot = 0.12 * big + 0.3 * big * out3(age / 22.0);
	float jag = 0.72 + 0.28 * sin(ang * 9.0 + 1.3 + 2.0 * sin(ang * 4.0)) * sin(ang * 5.0 + age * 0.05);
	float lean = cos(ang) > 0.3 ? 1.25 : 1.0; // thrown forward, away from the caster
	float r = foot + h * 0.9 * pow(v, 1.8);
	COLOR = vec4(v * v, 0.5 + 0.5 * v, 0.0, 1.0);
	UV = vec2(ang * 0.6, v);
	NORMAL = normalize(vec3(cos(ang), 0.4, sin(ang)));
	VERTEX = vec3(cos(ang) * r, h * v * (v > 0.0 ? jag : 1.0) * lean, sin(ang) * r);
	at = VERTEX;
	float lump = fbm(vec3(VERTEX.x * 2.3 - flow * 0.16, VERTEX.y * 3.0, VERTEX.z * 2.3)) - 0.5;
	VERTEX += NORMAL * lump * churn * 2.0 * (1.0 - COLOR.b);
	n_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
