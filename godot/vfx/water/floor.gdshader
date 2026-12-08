// Floor water: wet smear under the current, breaker wake and the hit-shape guide.
// The wake field itself is drawn by water_fields.gd when the core creates it (M6.1d).
// p is the aim frame in units (1 unit = 64 lab px).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "noise.gdshaderinc"

uniform vec2 trail[12]; // the airborne current seen from above
uniform float shade = 0.0;
uniform float front = 0.0; // breaker leading edge, units
uniform float surge = 0.0; // cosmetic wash behind the breaker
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
