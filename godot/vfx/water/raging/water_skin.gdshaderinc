// The approved Water basic attack skin (owner direction 2026-12-05), copied from
// res://spikes/water-05-rising-current-flight/water.gdshader (Water 08, Approved). Same colours,
// streaks, current lines, lace and foam. The only change: the caller supplies the two flow noises
// (warp, streak) so a closed ring can wrap them without a seam. Opaque and unshaded.
// at: object-space point; n, eye: world space; foam_w = COLOR.r and thin = COLOR.g in the original.
#include "res://vfx/water/raging/noise.gdshaderinc"

vec3 water_skin(vec3 at, vec3 n, vec3 eye, float warp, float streak, float foam_w, float thin, float flow, float base_foam) {
	if (dot(n, eye) < 0.0) {
		n = -n;
	}
	float cells = fbm(vec3(at.x * 6.0 - flow * 0.2, at.y * 6.0, at.z * 6.0) + warp * 1.5);
	float rim = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 2.2);
	float lit = dot(n, normalize(vec3(-0.35, 0.85, 0.4)));

	vec3 col = mix(vec3(0.008, 0.085, 0.23), vec3(0.015, 0.30, 0.52), smoothstep(0.0, 1.05, lit + (streak - 0.5) * 0.9));
	col = mix(col, vec3(0.04, 0.62, 0.66), clamp(thin * (0.35 + streak), 0.0, 1.0));
	col = mix(col, vec3(0.40, 0.90, 0.88), clamp(rim * 0.55 + smoothstep(0.68, 0.76, streak) * 0.3, 0.0, 1.0));
	col += vec3(0.55, 0.75, 0.78) * smoothstep(0.94, 0.99, lit + (warp - 0.5) * 0.5) * 0.4;

	float line = 1.0 - smoothstep(0.0, 0.022, abs(streak - 0.52));
	float veil = 1.0 - smoothstep(0.0, 0.025, abs(cells - 0.42));
	col = mix(col, vec3(0.45, 0.88, 0.92), max(line * 0.55, veil * 0.3));
	float weight = clamp(foam_w + base_foam * (1.0 - smoothstep(0.02, 0.45, at.y + (warp - 0.5) * 0.5)), 0.0, 1.0);

	float foam = smoothstep(0.58, 0.68, weight * 0.72 + (cells - 0.5) * 1.1 + (streak - 0.5) * 0.35 + weight * rim * 0.3);
	float lace = (1.0 - smoothstep(0.0, 0.035, abs(cells - 0.5))) * smoothstep(0.1, 0.5, weight);
	col = mix(col, vec3(0.62, 0.90, 0.94), lace * 0.8);
	col = mix(col, vec3(0.92, 0.98, 1.0) * (0.82 + 0.18 * clamp(lit, 0.0, 1.0)), foam);
	return col;
}

// The original UV-driven noises (UV.x along the flow, 0..3 over a body; UV.y across).
float skin_warp(vec2 uv, float flow) {
	return fbm(vec3(uv.x * 2.0 - flow * 0.07, uv.y * 5.0, 0.3));
}

float skin_streak(vec2 uv, float flow, float warp) {
	return fbm(vec3(uv.x * 2.4 - flow * 0.13, uv.y * 15.0 + warp * 4.0, flow * 0.02));
}
