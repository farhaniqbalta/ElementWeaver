// Water 23 · the floor along the beam's trail, drawn over the ground. trail[] holds TRAIL points (x, z) from the first
// contact to the end of the cut; cut is how far along it (0 to 1) the beam has cut so far.
//   the cut: a thin glowing groove with a foam lace edge and a darker wet band; steaming;
//   the fuse (the delay): the groove brightens from the caster out to the end, pulsing, bubbling;
//   after the eruption: a wide wet sheet along the line with a lace edge, puddles, drying away.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

#include "res://vfx/spells/sphere/noise.gdshaderinc"
#include "res://vfx/fusion/srgb.gdshaderinc"

const int TRAIL = 40;
uniform vec2 trail[40];
uniform float cut = 0.0; // 0 to 1
uniform float glow = 0.0; // the groove's light
uniform float fuse = 0.0; // 0 to 1, the brightening running out along the groove
uniform float pulse = 0.0;
uniform float boom = -1.0; // 0 to 1, how far the eruption has run (below 0: not yet)
uniform float sheet = 0.0; // the wet sheet's half width, m
uniform float wet = 0.0; // the wet sheet's strength
uniform float flow = 0.0;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// distance to the trail and how far along it (0 to 1) the nearest point is
	float best = 1e9;
	float along = 0.0;
	for (int i = 0; i < TRAIL - 1; i++) {
		vec2 a = trail[i];
		vec2 b = trail[i + 1];
		vec2 ab = b - a;
		float h = clamp(dot(at - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
		float d = length(at - a - ab * h);
		if (d < best) {
			best = d;
			along = (float(i) + h) / float(TRAIL - 1);
		}
	}
	float n = fbm(vec3(at * 5.0, flow * 0.02));
	float n2 = fbm(vec3(at * 11.0 + 7.0, flow * 0.04));
	float d = best + (n - 0.5) * 0.05;
	float on = 1.0 - smoothstep(cut - 0.004, cut + 0.004, along);
	float head = exp(-pow((along - cut) / 0.03, 2.0)) * step(0.001, cut) * glow; // the fresh cut is hottest
	vec3 col = vec3(0.01, 0.03, 0.10);
	float alpha = 0.0;
	// the wet band either side of the groove
	float band = on * (1.0 - smoothstep(0.12, 0.34, d));
	col = mix(col, vec3(0.02, 0.18, 0.36), band);
	alpha = max(alpha, band * 0.7);
	// the lace at its edge
	float lace = on * (1.0 - smoothstep(0.0, 0.025, abs(d - 0.2 - (n2 - 0.5) * 0.12))) * step(0.42, n);
	col = mix(col, vec3(0.65, 0.92, 0.96), lace * 0.8);
	alpha = max(alpha, lace * 0.8);
	// the fuse: the groove brightening from the caster outward, pulsing
	float lit = smoothstep(fuse, fuse - 0.08, along) * step(0.001, fuse);
	float hot = clamp(glow * (0.55 + 0.45 * head) + lit * (0.7 + 0.3 * pulse), 0.0, 1.6);
	// the groove itself: a thin glowing line, wider and hotter as the fuse lights it
	float w = 0.045 + 0.05 * lit + 0.03 * head;
	float groove = on * (1.0 - smoothstep(w * 0.4, w, d));
	float halo = on * exp(-d / (0.12 + 0.12 * lit)) * hot;
	col = mix(col, vec3(0.75, 0.97, 1.0), groove * clamp(hot, 0.2, 1.0));
	col += vec3(0.1, 0.55, 0.85) * halo * 0.9;
	alpha = max(alpha, max(groove, halo * 0.9));
	// bubbles boiling up out of the lit groove
	float bub = lit * on * step(0.78, fbm(vec3(at * 26.0, flow * 0.25))) * (1.0 - smoothstep(0.0, 0.16, d));
	col = mix(col, vec3(0.9, 1.0, 1.0), bub);
	alpha = max(alpha, bub);
	// after the eruption: a wide wet sheet along the whole line, its lace edge, current lines
	float run = step(0.0, boom) * smoothstep(boom, boom - 0.05, along);
	float sd = d / max(sheet, 0.001) + (n - 0.5) * 0.35;
	float sh = wet * run * (1.0 - smoothstep(0.85, 1.0, sd));
	float sl = wet * run * (1.0 - smoothstep(0.0, 0.05, abs(sd - 0.93))) * step(0.42, n);
	float cl = (1.0 - smoothstep(0.0, 0.03, abs(n2 - 0.5))) * sh;
	col = mix(col, vec3(0.02, 0.22, 0.42), sh * 0.85);
	col = mix(col, vec3(0.36, 0.78, 0.86), cl * 0.5);
	col = mix(col, vec3(0.75, 0.95, 0.98), sl);
	alpha = max(alpha, max(sh * 0.72, sl * 0.9));
	ALBEDO = to_linear(col); // game: the hues are linearised for the Mobile renderer
	ALPHA = clamp(alpha, 0.0, 1.0);
}
