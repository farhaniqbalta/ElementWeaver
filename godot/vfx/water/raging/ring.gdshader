// WH01 circulating horizontal ring, in the approved Water skin. The mesh is a bare UV grid and
// this shader builds the tube. UV.x runs around the ring, UV.y around the tube.
// Ring angle a maps to (cos a, 0, sin a). Units: 1 = 64 gameplay px.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://vfx/water/raging/water_skin.gdshaderinc"

uniform float ring_radius = 0.625;
uniform float tube = 0.11;
uniform float height = 0.32;
uniform float cover = 1.0;        // 0..1 fraction of the ring formed while gathering
uniform float cover_start = 0.0;  // ring angle where gathering began
uniform float flow_phase = 0.0;   // radians the water has circulated
uniform float flow = 0.0;         // ticks
uniform float aim_angle = 0.0;
uniform float bulge = 0.0;        // portion compressing toward the aim before a bolt
uniform float disperse = 0.0;     // 0..1 release
uniform float wave_amp = 0.025;
uniform float seed = 0.0;
uniform float churn = 0.03;

varying vec3 at;
varying vec3 n_world;
varying float v_fa;
varying float v_b;
varying float v_g;
varying float v_top;

void vertex() {
	float a = UV.x * TAU;
	float b = UV.y * TAU;
	float rel = mod(a - cover_start, TAU) / TAU;
	float head = cover * 1.15;
	float c = 1.0 - smoothstep(head - 0.15, head, rel);
	c *= mix(smoothstep(0.0, 0.12, rel), 1.0, smoothstep(0.8, 1.0, cover));

	float fa = a - flow_phase;
	float n = fbm(vec3(cos(fa) * 2.2, sin(fa) * 2.2, seed + flow * 0.004));
	float r = tube * (0.72 + 0.56 * n) * c;

	float d = mod(a - aim_angle + PI, TAU) - PI;
	float g = exp(-(d * d) / 0.12);
	r *= 1.0 + bulge * 0.85 * g;
	float off = bulge * 0.14 * g - bulge * 0.03;

	float R = ring_radius * (1.0 + disperse * 0.55) + off;
	r *= 1.0 - disperse;
	float h = height - disperse * 0.2 + wave_amp * sin(3.0 * fa + seed) + 0.015 * sin(2.0 * a + flow_phase * 0.4);

	vec3 rd = vec3(cos(a), 0.0, sin(a));
	vec3 up = vec3(0.0, 1.0, 0.0);
	float w = r * 1.15;
	float hh = r * 0.85;
	vec3 nrm = normalize(rd * cos(b) * hh + up * sin(b) * w);
	VERTEX = rd * R + up * h + rd * cos(b) * w + up * sin(b) * hh;
	// the approved skin's surface lumps
	float lump = fbm(vec3(VERTEX.x * 2.3 - flow * 0.16, VERTEX.y * 3.0, VERTEX.z * 2.3)) - 0.5;
	VERTEX += nrm * lump * churn * 2.0 * c * (1.0 - disperse);
	NORMAL = nrm;
	at = VERTEX;
	n_world = normalize(MODEL_NORMAL_MATRIX * nrm);
	v_fa = fa;
	v_b = b;
	v_g = g;
	v_top = sin(b);
}

void fragment() {
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// the original UV noises, wrapped around the ring so it has no seam; texture rides the circulation
	vec2 ring = vec2(cos(v_fa), sin(v_fa)) * ring_radius;
	float across = v_b / TAU;
	float warp = fbm(vec3(ring * 2.0, across * 5.0 + 0.3));
	float streak = fbm(vec3(ring * 2.4, across * 15.0 + warp * 4.0 + flow * 0.02));
	float foam_w = 0.12 + bulge * v_g * 0.55 + disperse * 0.5;
	float thin = clamp(0.25 + 0.35 * v_top, 0.0, 1.0);
	ALBEDO = water_skin(at, normalize(n_world), eye, warp, streak, foam_w, thin, flow, 0.0);
	if (disperse > 0.0 && fbm(vec3(at.x * 3.5, at.y * 5.0 + flow * 0.05, at.z * 3.5)) < disperse * 0.95) {
		discard;
	}
}
