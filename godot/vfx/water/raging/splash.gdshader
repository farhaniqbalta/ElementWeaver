// WH01 impact splash in the approved Water skin: a short whitewater crown that tears apart.
// Cosmetic, leaves nothing behind. UV.x around, UV.y base (0) to rim (1). Node Y is the splash axis.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://vfx/water/raging/water_skin.gdshaderinc"

uniform float prog = 0.0;   // 0..1 over the splash life
uniform float radius = 0.3;
uniform float crown_height = 0.32;
uniform float seed = 0.0;
uniform float flow = 0.0;

varying vec3 at;
varying vec3 n_world;
varying float v_v;
varying float v_a;

void vertex() {
	float a = UV.x * TAU;
	float v = UV.y;
	float grow = 1.0 - pow(1.0 - prog, 3.0);
	float jag = fbm(vec3(cos(a) * 3.0, sin(a) * 3.0, seed));
	float rad = radius * (0.2 + 0.8 * grow) * (0.35 + 0.85 * v) * (0.8 + 0.4 * jag);
	float h = crown_height * v * (0.4 + 0.6 * grow) * (1.0 - prog * 0.55) * (0.7 + 0.6 * jag);
	VERTEX = vec3(cos(a) * rad, h, sin(a) * rad);
	NORMAL = normalize(vec3(cos(a), 0.6, sin(a)));
	at = VERTEX;
	n_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_v = v;
	v_a = a;
}

void fragment() {
	float jag = fbm(vec3(cos(v_a) * 6.0, sin(v_a) * 6.0, seed + 2.0));
	float tear = fbm(vec3(cos(v_a) * 9.0, sin(v_a) * 9.0, v_v * 4.0 + seed));
	if (tear < prog * 0.8 + v_v * 0.2 - 0.05 || v_v > 0.62 + 0.35 * jag) {
		discard;
	}
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 c = vec2(cos(v_a), sin(v_a)) * 0.6;
	float warp = fbm(vec3(c * 2.0, v_v * 5.0 + 0.3));
	float streak = fbm(vec3(c * 2.4, v_v * 15.0 + warp * 4.0));
	ALBEDO = water_skin(at, normalize(n_world), eye, warp, streak, 0.45 + v_v * 0.5, 0.6, flow, 0.0);
}
