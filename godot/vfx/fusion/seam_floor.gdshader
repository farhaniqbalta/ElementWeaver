// Fusion 01 · the magma seam on the floor: the Earth fault's dark band and jagged crack; the heat running along the
// Source: ElementWeaver-Visual-Experiment lab/spikes/fusion-01-magma-seam (branch claude/brave-einstein-dm88aq). In the game: the effect's own frame (the plane is the effect's child at its origin), not world space.
// crack from where the fire landed (a fuse of red light); the crack splitting open into a channel of flowing lava with
// drifting crust plates whose seams glow, dark crusted banks, a hot glow and scorched ground round it; the vent's
// scorch and glow; then the crust closing over it all as it cools. World metres: the seam runs along +X at z = 0
// from seam_a to seam_b. Round mode: a pool of radius pool_r round centre instead, from a ring crack with radial
// cracks running in from the rim, the heat and the opening spreading out from the middle, the lava swirling. Fire
// first: the burning heat heat_patch (a bed of flickering embers) before the fault swallows it. The lava ramp is Earth 22's
// (glow.gdshader).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform float seam_a = 1.0;
uniform float seam_b = 5.375;
uniform float half_width = 0.345; // the channel's half width at its widest
uniform float fault = 0.0; // the fault's dark band
uniform float crack = 0.0; // how far along the crack has run (0..1)
uniform float ignite_x = 2.6; // where the fire landed
uniform float spread = 0.0; // m, how far the heat has run each way along the crack
uniform float open = 0.0; // m, how far the channel has split open each way
uniform float heat = 0.0; // 1 molten, 0 cold
uniform float crust = 0.25; // how much of the lava is crusted over
uniform float scorch = 0.0;
uniform float vent_x = 3.9;
uniform float vent = 0.0; // the vent's glow
uniform float vent_scorch = 0.0;
uniform float clock = 0.0; // seconds
uniform float fade = 1.0; // the whole mark, fading away at the end
uniform float round_mode = 0.0; // 1: the round pool
uniform vec2 centre = vec2(3.2, 0.0);
uniform float pool_r = 1.0;
uniform float heat_patch = 0.0; // fire first: the heat heat_patch burning
uniform vec2 patch_at = vec2(2.66, 0.0);
uniform float patch_r = 0.875;
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p *= 2.03; a *= 0.5; } return s / 0.9375; }

vec3 lava(float h) {
	vec3 c = mix(vec3(0.35, 0.03, 0.01), vec3(0.85, 0.2, 0.03), smoothstep(0.0, 0.35, h));
	c = mix(c, vec3(1.0, 0.55, 0.12), smoothstep(0.3, 0.7, h));
	return mix(c, vec3(1.0, 0.88, 0.6), smoothstep(0.75, 1.0, h));
}

// crust plates: distance to the nearest cell border (f2 - f1)
float plates(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 8.0, d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = hash2(i + g) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

void vertex() {
	world = VERTEX; // the effect's frame: the floor plane sits at its origin
}

void fragment() {
	bool rnd = round_mode > 0.5;
	float x = world.x;
	float z = world.z;
	vec2 rel = vec2(x, z) - centre;
	float r = length(rel);
	float len = seam_b - seam_a;
	float seg = 1.0;
	float zc = 0.0;
	float dz;
	float dc;
	float w;
	if (rnd) {
		vec2 dir = rel / max(r, 0.0001);
		w = pool_r * (0.84 + 0.28 * fbm(dir * 1.7 + 4.0)); // the rim wanders round the pool
		dz = r;
		dc = r;
	} else {
		seg = smoothstep(seam_a - 0.1, seam_a + 0.35, x) * (1.0 - smoothstep(seam_b - 0.35, seam_b + 0.1, x));
		zc = 0.06 * sin(x * 2.3) + 0.1 * (fbm(vec2(x * 1.4, 7.0)) - 0.5); // the crack wanders
		dz = abs(z - zc);
		dc = abs(x - ignite_x);
		w = half_width * (0.72 + 0.45 * fbm(vec2(x * 2.6, 3.1))) * seg;
	}
	float heated = 1.0 - smoothstep(spread - 0.35, spread, dc);
	float opened = 1.0 - smoothstep(open - 0.5, open, dc);
	float cw = rnd ? min(w, max(open - 0.15, 0.0)) : w * opened;
	vec3 col = vec3(0.0);
	float a = 0.0;
	// scorched ground round the seam and the vent, and under the heat heat_patch
	float sc = scorch * seg * (1.0 - smoothstep(cw + 0.15, cw + 0.85, dz + 0.25 * fbm(vec2(x * 3.0, z * 3.0))));
	float vr = length(vec2(x - vent_x, z - zc));
	sc = max(sc, vent_scorch * (1.0 - smoothstep(0.6, 1.9, vr + 0.5 * fbm(vec2(x, z) * 2.5))));
	float pd = length(vec2(x, z) - patch_at) + 0.25 * (fbm(vec2(x, z) * 3.0) - 0.5);
	sc = max(sc, scorch * (1.0 - smoothstep(patch_r * 0.9, patch_r * 1.3, pd)));
	col = vec3(0.07, 0.045, 0.04);
	a = sc * 0.72;
	// the fault's dark band of broken ground (a dark disc round the pool)
	float b0 = rnd ? pool_r * 0.95 : 0.3;
	float b1 = rnd ? pool_r * 1.4 : 0.62;
	float band = fault * seg * (1.0 - smoothstep(b0, b1, dz + 0.12 * fbm(vec2(x * 4.0, z * 4.0))));
	col = mix(col, vec3(0.16, 0.11, 0.08), band * (1.0 - sc));
	a = max(a, band * 0.5);
	// fire first: the heat heat_patch, a bed of embers flickering under the flames, and its glow on the ground
	if (heat_patch > 0.0) {
		float pm = heat_patch * (1.0 - smoothstep(patch_r * 0.7, patch_r * 1.02, pd));
		float emb = fbm(vec2(x, z) * 7.0 + vec2(0.0, clock * 0.7));
		float lit = smoothstep(0.42, 0.72, emb) * (0.65 + 0.35 * sin(clock * 9.0 + emb * 23.0));
		vec3 bed = mix(vec3(0.09, 0.04, 0.03), lava(0.3 + 0.65 * emb), lit);
		float pg = heat_patch * exp(-max(pd - patch_r * 0.7, 0.0) / 0.3) * 0.55;
		col = mix(col, lava(0.5), pg * (1.0 - pm));
		col = mix(col, bed, pm);
		a = max(a, max(pm * 0.95, pg));
	}
	// the hot glow on the ground round the channel and the vent
	float glow = heat * heated * seg * exp(-max(dz - cw, 0.0) / 0.22) * (1.0 - step(dz, cw * 0.85));
	glow = max(glow, vent * exp(-vr / 0.8));
	vec3 warm = lava(0.45 + 0.3 * glow);
	col = mix(col, warm, clamp(glow, 0.0, 1.0) * 0.85);
	a = max(a, clamp(glow, 0.0, 1.0) * 0.8);
	// hairline cracks running out from the channel, glowing near it
	float hn = rnd ? fbm(rel * 2.4 + 11.0) : fbm(vec2(x * 3.2, z * 1.1) + 11.0);
	float hair = 1.0 - smoothstep(0.0, 0.03, abs(hn - 0.5));
	float near = (1.0 - smoothstep(cw, cw + 0.7, dz)) * step(cw, dz) * seg * heated;
	col = mix(col, mix(vec3(0.08, 0.04, 0.03), lava(heat * 0.7), heat), hair * near * 0.9);
	a = max(a, hair * near * 0.85);
	// the fault's cracks: dark, then glowing as the heat runs along them. The line: one jagged crack. The pool: a ring
	// crack at the rim and seven cracks running in from it to the middle.
	float line;
	if (rnd) {
		float ring = (1.0 - smoothstep(0.012, 0.03, abs(r - w * 1.04))) * step(0.001, crack);
		float sector = atan(rel.y, rel.x) / 6.2831853 * 7.0 + 0.6 * (fbm(vec2(r * 4.0, 2.0)) - 0.5);
		float arc = abs(sector - floor(sector + 0.5)) * 6.2831853 / 7.0 * r;
		float spoke = (1.0 - smoothstep(0.01, 0.026, arc)) * step(w * (1.0 - crack), r) * step(r, w * 1.04) * step(0.001, crack);
		line = max(ring, spoke);
	} else {
		float cx = seam_a + crack * len;
		line = (1.0 - smoothstep(0.012, 0.03, abs(z - zc - 0.05 * (fbm(vec2(x * 7.0, 1.0)) - 0.5)))) * seg * step(x, cx);
	}
	vec3 crack_col = mix(vec3(0.06, 0.04, 0.03), lava(0.35 + 0.6 * heat), heated * step(0.01, heat));
	col = mix(col, crack_col, line);
	a = max(a, line);
	// the channel: flowing lava under drifting crust rafts (the pool's swirl round its middle)
	float inside = 1.0 - smoothstep(cw * 0.86, cw, dz);
	if (inside > 0.0 && cw > 0.005) {
		float f;
		float streak;
		float e;
		float local;
		if (rnd) {
			float turn = clock * 0.3 * (1.3 - min(r / pool_r, 1.0));
			vec2 rr = vec2(rel.x * cos(turn) - rel.y * sin(turn), rel.x * sin(turn) + rel.y * cos(turn));
			vec2 q = rr * 1.6;
			f = fbm(q * 3.0 + vec2(fbm(q * 2.0 + clock * 0.15), clock * 0.1));
			streak = fbm(vec2(r * 12.0 + 2.0 * f, 0.0) + rr * 1.2); // rings of flow round the middle
			e = plates(rr * 2.8 + 3.0);
			local = clamp(crust + 0.7 * (fbm(rr * 0.9 + 5.0) - 0.5), 0.0, 1.0);
		} else {
			vec2 q = vec2(x - clock * 0.22, z * 2.2);
			f = fbm(q * 3.0 + vec2(fbm(q * 2.0 + clock * 0.15), clock * 0.1));
			streak = fbm(vec2((x - clock * 0.3) * 1.6, z * 14.0 + 2.0 * f)); // flow lines drawn out along the seam
			e = plates(vec2(x * 2.4 - clock * 0.12, z * 3.6 + 0.3 * sin(x * 2.0 + clock * 0.3)));
			local = clamp(crust + 0.7 * (fbm(vec2(x * 0.8 - clock * 0.08, 5.0)) - 0.5), 0.0, 1.0);
		}
		float core = 1.0 - dz / max(cw, 0.001);
		float h = heat * (0.3 + 0.45 * f + 0.22 * smoothstep(0.45, 0.7, streak) + 0.2 * core);
		vec3 molten = lava(h);
		// big crust rafts; open lava in some stretches, crusted over in others
		float thr = mix(0.38, 0.015, local);
		float plate = smoothstep(thr, thr + 0.05, e) * smoothstep(0.2, 0.7, core + local * 0.6);
		vec3 rock = mix(vec3(0.09, 0.05, 0.04), vec3(0.22, 0.12, 0.08), vnoise(vec2(x, z) * 30.0));
		vec3 c = mix(molten, rock, plate);
		float seam_glow = (1.0 - smoothstep(0.0, thr + 0.02, e)) * (1.0 - plate);
		c += lava(heat) * seam_glow * heat * 0.5;
		float bank = 1.0 - smoothstep(0.0, rnd ? 0.22 : 0.35, core); // dark crusted banks
		c = mix(c, rock * 0.8, bank * mix(0.75, 1.0, crust));
		col = mix(col, c, inside);
		a = max(a, inside);
	}
	ALBEDO = to_linear(col);
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
