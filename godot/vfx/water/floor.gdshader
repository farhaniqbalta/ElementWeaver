// Floor water: wet smear under the current, breaker wake, the real wake field and the hit-shape guide.
// p is the aim frame in units (1 unit = 64 lab px).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "noise.gdshaderinc"

uniform vec2 trail[12]; // the airborne current seen from above
uniform float shade = 0.0;
uniform float front = 0.0; // breaker leading edge, units
uniform float surge = 0.0; // cosmetic wash behind the breaker
uniform float field = 0.0; // the real wake: circle r 40 px at 200 px
uniform float flow = 0.0;
uniform vec4 arc = vec4(0.0); // guide: range, half angle, centre angle (radians), on
uniform vec3 disc = vec3(0.0); // guide: centre x, radius, on
varying vec2 p;

void vertex() {
	p = VERTEX.xz + vec2(3.5, 0.0);
}

void fragment() {
	float d = 100.0;
	for (int i = 0; i < 11; i++) {
		vec2 a = trail[i];
		vec2 ab = trail[i + 1] - a;
		d = min(d, length(p - a - ab * clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0)));
	}
	float n = fbm(vec3(p * 3.2, flow * 0.04));
	float fine = fbm(vec3(p.x * 5.0 - flow * 0.12, p.y * 6.0, 1.0) + n);
	float lace = 1.0 - smoothstep(0.0, 0.045, abs(fine - 0.5));

	// airborne water casts a soft shadow and wets nothing
	vec3 col = vec3(0.002, 0.004, 0.02);
	float alpha = (1.0 - smoothstep(0.04, 0.42, d + (n - 0.5) * 0.08)) * shade * 0.55;

	float half_width = mix(0.35, 1.15, clamp(p.x / max(front, 0.1), 0.0, 1.0));
	float wash = (1.0 - smoothstep(0.65, 1.05, abs(p.y) / half_width + (n - 0.5) * 0.7))
			* smoothstep(0.2, 1.1, p.x) * (1.0 - smoothstep(front - 0.35, front + 0.1, p.x + (n - 0.5) * 0.4)) * surge;
	col = mix(col, mix(vec3(0.015, 0.26, 0.42), vec3(0.72, 0.93, 0.96), max(lace, smoothstep(0.62, 0.75, fine))), wash);
	alpha = max(alpha, wash * 0.78);

	// whitewater skirt just ahead of and under the breaking front
	float boil = (1.0 - smoothstep(0.25, 0.7, length((p - vec2(front - 0.35, 0.15)) * vec2(0.85, 0.55)) + (fine - 0.5) * 0.9)) * surge * step(front, 7.3);
	col = mix(col, vec3(0.88, 0.97, 1.0), smoothstep(0.35, 0.65, fine + boil * 0.3) * boil);
	alpha = max(alpha, boil * 0.9);

	// the field: a still, deep, irregular puddle with a broken foam shoreline (no ring), circle r about 40 px
	vec2 q = p - vec2(200.0 / 64.0, 0.0);
	float warped = length(q) + (fbm(vec3(q * 4.5, 7.0)) - 0.5) * 0.34 + (fbm(vec3(q * 11.0, 3.0)) - 0.5) * 0.1;
	float edge = 40.0 / 64.0;
	float pool = (1.0 - smoothstep(edge - 0.03, edge + 0.03, warped)) * field;
	float swirl = fbm(vec3(q * 3.0 + vec2(flow * 0.006, 0.0), flow * 0.012));
	float glint = (1.0 - smoothstep(0.0, 0.03, abs(fbm(vec3(q * 5.0 + swirl * 2.0, flow * 0.02)) - 0.5))) * 0.45;
	float shore = smoothstep(edge - 0.16, edge - 0.02, warped) * smoothstep(0.42, 0.62, fbm(vec3(q * 9.0, flow * 0.03)));
	vec3 water = mix(vec3(0.008, 0.12, 0.24), vec3(0.02, 0.28, 0.40), swirl);
	water = mix(water, vec3(0.40, 0.78, 0.86), max(glint, shore * 0.8));
	col = mix(col, water, pool);
	alpha = max(alpha, pool * 0.88);

	if (arc.w > 0.0 || disc.z > 0.0) {
		float line = 0.0;
		float len = length(p);
		float ang = atan(p.y, p.x) - arc.z;
		if (arc.w > 0.0) {
			float curve = abs(len - arc.x) < 0.025 && abs(ang) < arc.y ? 1.0 : 0.0;
			float sides = abs(abs(ang) - arc.y) * len < 0.02 && len < arc.x ? 1.0 : 0.0;
			line = max(curve, sides);
		}
		if (disc.z > 0.0 && abs(length(p - vec2(disc.x, 0.0)) - disc.y) < 0.025) {
			line = 1.0;
		}
		col = mix(col, vec3(1.0, 0.35, 0.12), line);
		alpha = max(alpha, line);
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.97);
}
