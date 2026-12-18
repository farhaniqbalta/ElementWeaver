// Source: ElementWeaver-Visual-Experiment lab/spikes/fusion-03-mud-trench (branch claude/brave-einstein-dm88aq). In the game: the effect's own frame (the plane is the effect's child at its origin), not world space.
// Fusion 03 · the mud trench on the floor, Fusion 01's seam_floor turned from lava to mud: the Earth fault's dark band
// and jagged crack; the water running along the crack from where it touched (a dark, glistening soak); the crack
// splitting open behind it into a channel of thick, slow mud (glossy, with a cool sky sheen, standing water in the
// hollows, gloopy rings where bubbles rise), wet dark banks and spattered mud round it; then the mud drying out to pale
// cracked clay at the end of its life. World metres: the trench runs along +X at z = 0 from seam_a to seam_b. Round
// mode: a pool of radius pool_r round centre, from a ring crack with radial cracks running in from the rim, the soak
// and the opening spreading out from the middle, the mud turning slowly. The water: the tide crest's wet track and the
// wake (a puddle in the Water 08 palette, with ripples and a lace of foam), drained into the crack by the fusion.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform float seam_a = 1.0;
uniform float seam_b = 5.375;
uniform float half_width = 0.345; // the channel's half width at its widest
uniform float fault = 0.0; // the fault's dark band
uniform float crack = 0.0; // how far along the crack has run (0..1)
uniform float touch_x = 2.6; // where the water touched
uniform float spread = 0.0; // m, how far the soak has run each way along the crack
uniform float open = 0.0; // m, how far the channel has split open each way
uniform float wetness = 0.0; // 1 fresh mud, 0 none
uniform float dry = 0.0; // 0 wet, 1 dried out to cracked clay
uniform float splat = 0.0; // mud spattered round the trench
uniform float clock = 0.0; // seconds
uniform float fade = 1.0; // the whole mark, fading away at the end
uniform float round_mode = 0.0; // 1: the round pool
uniform vec2 centre = vec2(3.2, 0.0);
uniform float pool_r = 1.0;
uniform float wake = 0.0; // the puddle
uniform vec2 wake_at = vec2(2.66, 0.0);
uniform float wake_r = 0.625;
uniform float drain = 0.0; // the puddle pulled into the crack
uniform float track_from = 1.0;
uniform float tide_x = 0.0; // the tide crest's front
uniform float tide_track = 0.0;
uniform float tide_half = 0.8;
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p *= 2.03; a *= 0.5; } return s / 0.9375; }

// the mud's tones, deep to the light catching a ridge
vec3 mud(float h) {
	vec3 c = mix(vec3(0.075, 0.045, 0.03), vec3(0.2, 0.13, 0.075), smoothstep(0.1, 0.55, h));
	return mix(c, vec3(0.36, 0.26, 0.16), smoothstep(0.55, 1.0, h));
}

// cells: distance to the nearest cell border (f2 - f1), for the dried clay's cracks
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

// the rings of gloopy bubbles rising through the mud: distance to the nearest ring, and how fresh it is
vec2 gloops(vec2 p, float t) {
	vec2 i = floor(p), f = fract(p);
	float d = 8.0;
	float fresh = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 h = hash2(i + g);
			float life = fract(t * (0.25 + 0.2 * h.x) + h.y); // each one rises, spreads a ring and settles
			float r = 0.05 + 0.4 * life;
			float dd = abs(length(g + h * 0.8 + 0.1 - f) - r);
			if (dd < d) { d = dd; fresh = (1.0 - life) * step(0.5, hash(i + g + 7.0)); }
		}
	}
	return vec2(d, fresh);
}

void vertex() {
	world = VERTEX; // the effect's frame: the floor plane sits at its origin
}

void fragment() {
	bool rnd = round_mode > 0.5;
	float x = world.x;
	float z = world.z;
	vec2 q = vec2(x, z);
	vec2 rel = q - centre;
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
		dc = abs(x - touch_x);
		w = half_width * (0.72 + 0.45 * fbm(vec2(x * 2.6, 3.1))) * seg;
	}
	float soaked = 1.0 - smoothstep(spread - 0.35, spread, dc);
	float opened = 1.0 - smoothstep(open - 0.5, open, dc);
	float cw = rnd ? min(w, max(open - 0.15, 0.0)) : w * opened;
	float n = fbm(q * 3.0);
	vec3 col = vec3(0.0);
	float a = 0.0;
	// the tide crest's wet track: ragged streaks of wet ground behind it
	float n2 = fbm(q * 1.3 + 7.0);
	float track = tide_track * smoothstep(track_from - 0.1, track_from + 0.6, x) * (1.0 - smoothstep(tide_x - 0.4, tide_x, x))
			* (1.0 - smoothstep(tide_half * 0.3, tide_half * 0.85, abs(z) + 0.5 * (n2 - 0.5)))
			* smoothstep(0.35, 0.6, fbm(q * vec2(1.5, 5.0) + 2.0));
	// wet dark ground round the trench, spattered with flecks of mud
	float wet_round = splat * seg * soaked * (1.0 - smoothstep(cw + 0.1, cw + 0.75, dz + 0.3 * (n - 0.5)));
	float flecks = splat * seg * soaked * smoothstep(0.66, 0.72, fbm(q * 7.0 + 3.0)) * (1.0 - smoothstep(cw + 0.2, cw + 1.1, dz + 0.4 * (n - 0.5)));
	float damp = max(track * 0.45, wet_round * 0.55);
	col = mix(vec3(0.05, 0.045, 0.07), vec3(0.09, 0.06, 0.045), splat * (1.0 - dry * 0.5));
	a = damp;
	col = mix(col, mix(vec3(0.16, 0.1, 0.06), vec3(0.3, 0.25, 0.19), dry), flecks);
	a = max(a, flecks * 0.9);
	// the fault's dark band of broken ground (a dark disc round the pool)
	float b0 = rnd ? pool_r * 0.95 : 0.3;
	float b1 = rnd ? pool_r * 1.4 : 0.62;
	float band = fault * seg * (1.0 - smoothstep(b0, b1, dz + 0.12 * fbm(vec2(x * 4.0, z * 4.0))));
	col = mix(col, vec3(0.16, 0.11, 0.08) * (1.0 - 0.35 * soaked * (1.0 - dry)), band * (1.0 - flecks));
	a = max(a, band * 0.5);
	// the wake: a puddle with ripples and lace; drained, it is pulled in toward the crack and sinks into it
	if (wake > 0.0) {
		vec2 wq = q - wake_at;
		wq.y /= max(1.0 - 0.75 * drain, 0.05); // squeezed in toward the crack
		float wr = length(wq);
		float edge = wake_r * (0.9 + 0.2 * fbm(normalize(wq + 0.0001) * 2.0 + 3.0)) * (1.0 - 0.35 * drain);
		float inside = wake * (1.0 - smoothstep(edge * 0.9, edge, wr));
		float swirl = drain * 3.0 / (0.3 + wr);
		vec2 sq = vec2(wq.x * cos(swirl) - wq.y * sin(swirl), wq.x * sin(swirl) + wq.y * cos(swirl));
		float f = fbm(sq * 5.0 + vec2(clock * 0.3, -clock * 0.2));
		vec3 wc = mix(vec3(0.008, 0.085, 0.23), vec3(0.015, 0.30, 0.52), smoothstep(0.2, 0.8, f));
		wc = mix(wc, vec3(0.04, 0.62, 0.66), smoothstep(0.55, 0.85, wr / edge) * 0.6);
		float ring = 1.0 - smoothstep(0.0, 0.05, abs(fract(wr * 6.0 - clock * 1.3) - 0.5) - 0.4);
		wc = mix(wc, vec3(0.40, 0.90, 0.88), ring * 0.15 * smoothstep(0.15, 0.6, wr / edge));
		float lace = 1.0 - smoothstep(0.0, 0.035, abs(fbm(sq * 9.0 + clock * 0.2) - 0.5));
		wc = mix(wc, vec3(0.62, 0.90, 0.94), lace * (0.35 + 0.6 * smoothstep(0.75, 0.97, wr / edge)));
		wc = mix(wc, vec3(0.2, 0.14, 0.09), drain * 0.6 * smoothstep(0.3, 0.8, f)); // clouding with silt as it drains
		col = mix(col, wc, inside);
		a = max(a, inside);
	}
	// the soak: dark wet cracks seeping out from the channel, with a glint
	float hn = rnd ? fbm(rel * 2.4 + 11.0) : fbm(vec2(x * 3.2, z * 1.1) + 11.0);
	float hair = 1.0 - smoothstep(0.0, 0.03, abs(hn - 0.5));
	float near = (1.0 - smoothstep(cw, cw + 0.55, dz)) * step(cw, dz) * seg * soaked * wetness;
	col = mix(col, mix(vec3(0.03, 0.025, 0.03), vec3(0.2, 0.17, 0.14), dry), hair * near * 0.9);
	a = max(a, hair * near * 0.8);
	// the fault's cracks: dark, then wet and glistening as the water runs along them. The line: one jagged crack. The
	// pool: a ring crack at the rim and seven cracks running in from it to the middle.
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
	float sheen_line = soaked * wetness * (0.55 + 0.45 * sin(clock * 3.0 + dc * 9.0));
	vec3 crack_col = mix(vec3(0.06, 0.04, 0.03), vec3(0.42, 0.46, 0.52), sheen_line * 0.45);
	col = mix(col, crack_col, line);
	a = max(a, line);
	// the channel: thick, slow mud (the pool's turning slowly round its middle)
	float inside = 1.0 - smoothstep(cw * 0.86, cw, dz);
	if (inside > 0.0 && cw > 0.005) {
		vec2 mq;
		float along;
		if (rnd) {
			float turn = clock * 0.08 * (1.3 - min(r / pool_r, 1.0));
			mq = vec2(rel.x * cos(turn) - rel.y * sin(turn), rel.x * sin(turn) + rel.y * cos(turn));
			along = r;
		} else {
			mq = vec2(x - clock * 0.05, z * 1.8);
			along = x;
		}
		float f = fbm(mq * 2.6 + vec2(fbm(mq * 1.7 + clock * 0.04), clock * 0.03));
		float core = 1.0 - dz / max(cw, 0.001);
		// thick folds: the light catching their ridges
		float fold = fbm(mq * vec2(4.0, 7.0) + 2.0 * f);
		float h = 0.25 + 0.45 * f + 0.3 * smoothstep(0.5, 0.75, fold) - 0.15 * (1.0 - core);
		vec3 m = mud(h);
		// the wet sheen: the sky caught on the slick top, broken by the folds
		float sheen = smoothstep(0.6, 0.72, fold) * smoothstep(0.4, 0.7, f) * (1.0 - dry);
		m = mix(m, vec3(0.5, 0.53, 0.6), sheen * 0.55 * wetness);
		// standing water in the hollows: a dull reflective film with ripples
		float pool = smoothstep(0.6, 0.66, fbm(mq * 1.3 + 9.0)) * smoothstep(0.25, 0.5, core) * (1.0 - smoothstep(0.0, 0.6, dry));
		vec3 film = mix(vec3(0.12, 0.13, 0.15), vec3(0.32, 0.36, 0.42), smoothstep(0.3, 0.8, fbm(mq * 3.0 + clock * 0.1)));
		float rip = 1.0 - smoothstep(0.0, 0.06, abs(fract(fbm(mq * 2.0) * 6.0 - clock * 0.6) - 0.5) - 0.38);
		film = mix(film, vec3(0.6, 0.64, 0.7), rip * 0.25);
		m = mix(m, film, pool * 0.85 * wetness);
		// gloops: rings spreading where bubbles rise through the mud
		vec2 gl = gloops(mq * 3.2, clock);
		float ring = (1.0 - smoothstep(0.0, 0.05, gl.x)) * gl.y * (1.0 - dry) * smoothstep(0.2, 0.5, core);
		m = mix(m, mud(0.9), ring * 0.7);
		// the banks: a thick dark rim of heaped mud, a lighter lip where it catches the light
		float bank = 1.0 - smoothstep(0.0, rnd ? 0.2 : 0.32, core);
		m = mix(m, mud(0.08), bank * 0.7);
		m = mix(m, mud(0.75), (1.0 - smoothstep(0.0, 0.08, abs(core - 0.12))) * 0.5);
		// drying out: the mud pales to clay and crazes into plates with dark cracks
		vec3 clay = mix(vec3(0.27, 0.21, 0.15), vec3(0.42, 0.35, 0.26), smoothstep(0.2, 0.8, f));
		float plate_e = plates(vec2(x, z) * (rnd ? 4.5 : 5.0) + 2.0);
		float craze = (1.0 - smoothstep(0.02, 0.07, plate_e)) * smoothstep(0.35, 0.9, dry);
		clay = mix(clay, vec3(0.08, 0.06, 0.05), craze);
		clay = mix(clay, clay * 0.75, bank);
		m = mix(m, clay, smoothstep(0.0, 1.0, dry));
		col = mix(col, m, inside);
		a = max(a, inside);
	}
	ALBEDO = to_linear(col);
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
