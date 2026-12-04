// Copy of Water 09's floor with shallow, see-through water.
// Storm darkening and soaked ground, the real pool and flood fields, and the hit-area guide.
// p is the storm frame in units (1 unit = 64 lab px).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://vfx/water/noise.gdshaderinc"

uniform vec4 pools[16]; // x, z, radius, alpha
uniform float flood[16];
uniform int count = 0;
uniform float flow = 0.0;
uniform float cover = 4.7;
uniform float rain = 0.0;
uniform float shade = 0.0;
uniform float damp = 0.0;
uniform float guide = 0.0;
varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

// one random raindrop ripple per grid cell
float ripples(vec2 at) {
	vec2 cell = floor(at * 3.0);
	float h = hash(vec3(cell, 1.0));
	float age = fract(flow * 0.028 + h);
	float which = floor(flow * 0.028 + h);
	vec2 centre = vec2(hash(vec3(cell, which + 2.0)), hash(vec3(cell, which + 9.0))) * 0.5 + 0.25;
	float d = length(fract(at * 3.0) - centre);
	return (1.0 - smoothstep(0.0, 0.035, abs(d - age * 0.25))) * (1.0 - age);
}

void fragment() {
	float n = fbm(vec3(p * 1.6, flow * 0.004));
	float edge = length(p) + (n - 0.5) * 0.4 + (fbm(vec3(p * 6.0, 11.0)) - 0.5) * 0.18;
	float under = 1.0 - smoothstep(cover - 0.45, cover + 0.15, edge);
	vec3 col = vec3(0.004, 0.012, 0.04);
	float alpha = under * shade * (0.2 + 0.28 * n);

	// wet sheen where it has rained: cosmetic only
	float film = (1.0 - smoothstep(3.9, 4.8, edge)) * damp;
	float sheen = smoothstep(0.56, 0.72, fbm(vec3(p * 2.3 + n, flow * 0.006)));
	col = mix(col, vec3(0.16, 0.30, 0.46), film * sheen * 0.7);
	alpha = max(alpha, film * sheen * 0.3);

	// the real fields: still, deep, irregular water with a broken foam shoreline; floods deeper and busier
	float rough = (fbm(vec3(p * 3.0, 7.0)) - 0.5) * 0.5 + (fbm(vec3(p * 9.0, 3.0)) - 0.5) * 0.14;
	float pool = 0.0;
	float shore = 0.0;
	float deep = 0.0;
	float line = 0.0;
	for (int i = 0; i < count; i++) {
		float d = length(p - pools[i].xy);
		float warped = d + rough;
		float r = pools[i].z;
		float here = (1.0 - smoothstep(r - 0.04, r + 0.04, warped)) * pools[i].w;
		pool = max(pool, here);
		deep = max(deep, here * flood[i]);
		shore = max(shore, smoothstep(r - 0.2, r - 0.03, warped) * here);
		if (guide > 0.0 && abs(d - r) < 0.025) {
			line = 1.0;
		}
	}
	float swirl = fbm(vec3(p * 2.2 + vec2(flow * 0.004, 0.0), flow * 0.009));
	float glint = (1.0 - smoothstep(0.0, 0.03, abs(fbm(vec3(p * 3.6 + swirl * 2.0, flow * 0.016)) - 0.5))) * 0.5;
	vec3 water = mix(vec3(0.01, 0.15, 0.30), vec3(0.03, 0.36, 0.50), swirl);
	water = mix(water, vec3(0.006, 0.09, 0.22), deep * (1.0 - swirl));
	water = mix(water, vec3(0.45, 0.82, 0.9), max(glint * (0.6 + deep * 0.6), shore * smoothstep(0.4, 0.62, fbm(vec3(p * 7.0, flow * 0.02)))));
	water = mix(water, vec3(0.8, 0.94, 1.0), ripples(p) * rain * 0.8);
	col = mix(col, water, smoothstep(0.0, 0.2, pool));
	alpha = max(alpha, max(pool * 0.55, shore * 0.9));

	// ripples on the soaked ground between the fields
	float drop = ripples(p * 1.37 + 3.1) * under * rain * (1.0 - pool);
	col = mix(col, vec3(0.55, 0.75, 0.9), drop * 0.7);
	alpha = max(alpha, drop * 0.45);

	if (guide > 0.0 && (abs(length(p) - guide) < 0.03 || line > 0.0)) {
		col = vec3(1.0, 0.35, 0.12);
		alpha = 1.0;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
