// WD01 destination pool (the real wet field). The puddle look is the approved Water basic attack
// field (copied from res://spikes/water-05-rising-current-flight/floor.gdshader): a still, deep,
// irregular puddle with a broken foam shoreline, no ring. Added: the spread when it is deposited,
// a few settling ripples, and fades for expiry and replacement. Quad in local XZ, centred.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://vfx/water/raging/noise.gdshaderinc"

uniform float edge = 0.9375;  // field radius in units (60 px)
uniform float spread = 1.0;   // 0..1 settling out to the full field
uniform float field = 1.0;    // 0..1 presence (expiry / replacement fade)
uniform float flow = 0.0;     // ticks
uniform float age = 0.0;      // ticks since deposit
uniform vec2 inflow = vec2(0.0, -1.0); // direction the rider arrived from (local)
varying vec2 q;

void vertex() {
	q = VERTEX.xz;
}

void fragment() {
	float r_now = edge * mix(0.45, 1.0, spread);
	float warped = length(q) + (fbm(vec3(q * 4.5, 7.0)) - 0.5) * 0.34 + (fbm(vec3(q * 11.0, 3.0)) - 0.5) * 0.1;
	float pool = (1.0 - smoothstep(r_now - 0.03, r_now + 0.03, warped)) * field;
	float swirl = fbm(vec3(q * 3.0 + vec2(flow * 0.006, 0.0), flow * 0.012));
	float glint = (1.0 - smoothstep(0.0, 0.03, abs(fbm(vec3(q * 5.0 + swirl * 2.0, flow * 0.02)) - 0.5))) * 0.45;
	float shore = smoothstep(r_now - 0.16, r_now - 0.02, warped) * smoothstep(0.42, 0.62, fbm(vec3(q * 9.0, flow * 0.03)));
	vec3 water = mix(vec3(0.008, 0.12, 0.24), vec3(0.02, 0.28, 0.40), swirl);
	water = mix(water, vec3(0.40, 0.78, 0.86), max(glint, shore * 0.8));
	// settling: two soft ripples run out from the landing, the arrival side foams briefly
	float rip = 0.0;
	for (int i = 0; i < 2; i++) {
		float front = (age - float(i) * 9.0) * 0.022;
		float life = 1.0 - smoothstep(0.0, 40.0, age - float(i) * 9.0);
		rip += (1.0 - smoothstep(0.0, 0.045, abs(warped - front))) * step(0.0, front) * life;
	}
	float wash = smoothstep(0.2, 0.9, dot(normalize(q + vec2(0.0001)), -inflow)) * smoothstep(r_now * 0.4, r_now, warped)
			* (1.0 - smoothstep(0.0, 30.0, age)) * smoothstep(0.45, 0.6, fbm(vec3(q * 8.0, flow * 0.05)));
	water = mix(water, vec3(0.62, 0.90, 0.94), clamp(rip * 0.5 + wash * 0.8, 0.0, 1.0));
	ALBEDO = water;
	ALPHA = clamp(pool * 0.88, 0.0, 0.97);
}
