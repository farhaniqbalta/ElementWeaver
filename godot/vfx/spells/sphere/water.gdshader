// Copied unchanged from water-05-rising-current-flight via Water 20: the owner-approved Water 08 skin (owner rule 2026-12-05).
// Opaque stylised water: deep azure interior, teal/aqua thin parts, broad highlights, torn foam.
// UV.x runs along the flow, UV.y across it. COLOR.r = foam weight, COLOR.g = thinness (aqua).
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "noise.gdshaderinc"

uniform float flow = 0.0; // action ticks
uniform float churn = 0.05; // surface irregularity, units
uniform float erode = 0.0; // 0 whole, 1 gone
uniform float base_foam = 0.0; // whitewater climbing from the floor
varying vec3 at;
varying vec3 n_world;

void vertex() {
	at = VERTEX;
	float lump = fbm(vec3(VERTEX.x * 2.3 - flow * 0.16, VERTEX.y * 3.0, VERTEX.z * 2.3)) - 0.5;
	VERTEX += NORMAL * lump * churn * 2.0 * (1.0 - COLOR.b);
	n_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(n_world);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	if (dot(n, eye) < 0.0) {
		n = -n;
	}
	float warp = fbm(vec3(UV.x * 2.0 - flow * 0.07, UV.y * 5.0, 0.3));
	float streak = fbm(vec3(UV.x * 2.4 - flow * 0.13, UV.y * 15.0 + warp * 4.0, flow * 0.02));
	float cells = fbm(vec3(at.x * 6.0 - flow * 0.2, at.y * 6.0, at.z * 6.0) + warp * 1.5);
	float rim = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 2.2);
	float lit = dot(n, normalize(vec3(-0.35, 0.85, 0.4)));

	vec3 col = mix(vec3(0.008, 0.085, 0.23), vec3(0.015, 0.30, 0.52), smoothstep(0.0, 1.05, lit + (streak - 0.5) * 0.9));
	col = mix(col, vec3(0.04, 0.62, 0.66), clamp(COLOR.g * (0.35 + streak), 0.0, 1.0));
	col = mix(col, vec3(0.40, 0.90, 0.88), clamp(rim * 0.55 + smoothstep(0.68, 0.76, streak) * 0.3, 0.0, 1.0));
	col += vec3(0.55, 0.75, 0.78) * smoothstep(0.94, 0.99, lit + (warp - 0.5) * 0.5) * 0.4;

	// thin current lines along the flow, and faint lace over the whole skin
	float line = 1.0 - smoothstep(0.0, 0.022, abs(streak - 0.52));
	float veil = 1.0 - smoothstep(0.0, 0.025, abs(cells - 0.42));
	col = mix(col, vec3(0.45, 0.88, 0.92), max(line * 0.55, veil * 0.3));
	float weight = clamp(COLOR.r + base_foam * (1.0 - smoothstep(0.02, 0.45, at.y + (warp - 0.5) * 0.5)), 0.0, 1.0);

	float foam = smoothstep(0.58, 0.68, weight * 0.72 + (cells - 0.5) * 1.1 + (streak - 0.5) * 0.35 + weight * rim * 0.3);
	float lace = (1.0 - smoothstep(0.0, 0.035, abs(cells - 0.5))) * smoothstep(0.1, 0.5, weight);
	col = mix(col, vec3(0.62, 0.90, 0.94), lace * 0.8);
	col = mix(col, vec3(0.92, 0.98, 1.0) * (0.82 + 0.18 * clamp(lit, 0.0, 1.0)), foam);

	if (erode > 0.0 && fbm(vec3(at.x * 3.5, at.y * 5.0 + flow * 0.05, at.z * 3.5)) < erode * 0.95) {
		discard;
	}
	ALBEDO = col;
}
