// Source: ElementWeaver-Visual-Experiment lab/spikes/fusion-02-steam (branch claude/brave-einstein-dm88aq). In the game: the effect's frame (world minus `origin`, the effect's position).
// Fusion 02 · the steam's marks on the floor, drawn over the ground in world metres:
//   the fire wave's scorched track and the heat patch (a bed of flickering embers and its glow), which smoulders on
//   under the steam once the water has put its flames out;
//   the tide crest's wet track and the wake (a puddle in the Water 08 palette, with ripples and a lace of foam), which
//   boils and shrinks away as the steam rises from it, leaving a dark damp stain;
//   the cloud's soft shadow, where the cloud is;
//   the pressure burst's residue, the game's wet_ground: a dark glossy wet patch with puddles that glint.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform float clock = 0.0; // seconds
uniform vec2 src = vec2(2.4, 0.0); // where the steam forms
uniform float track_from = 0.9; // where the waves set off (x)
uniform float fire_x = -10.0; // how far the fire wave's scorched track runs (x)
uniform float fire_track = 0.0;
uniform float fire_half = 0.62;
uniform float tide_x = -10.0; // how far the tide crest's wet track runs (x)
uniform float tide_track = 0.0;
uniform float tide_half = 1.0;
uniform float heat_patch = 0.0; // the heat patch burning (flames)
uniform float ember = 0.0; // its ember bed glowing (on after the flames are out)
uniform float patch_r = 0.875;
uniform float scorch = 0.0;
uniform float wake = 0.0; // the puddle
uniform float wake_r = 0.625;
uniform float boil = 0.0;
uniform float damp = 0.0;
uniform vec2 cloud_at = vec2(2.4, 0.0);
uniform float cloud = 0.0; // the cloud's shadow
uniform float cloud_r = 1.1;
uniform vec2 residue_at = vec2(4.6, -0.9);
uniform float residue = 0.0; // the wet ground left by the burst
uniform float residue_r = 1.3;
uniform float residue_grow = 1.0; // 0 to 1: the wet splash spreading out

uniform vec3 origin; // the effect's position: the plane moves with the cloud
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

// nearest-cell distance, for the bubbles
float cells(vec2 p, float t) {
	vec2 i = floor(p), f = fract(p);
	float d = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 h = hash2(i + g);
			float life = fract(t * (0.8 + h.x) + h.y); // each bubble swells and pops
			float r = 0.08 + 0.3 * life;
			d = min(d, length(g + h * 0.8 + 0.1 - f) - r);
		}
	}
	return d;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origin; // the effect's frame
}

void fragment() {
	vec2 q = world.xz;
	float n = fbm(q * 3.0);
	vec3 col = vec3(0.0);
	float a = 0.0;
	// wet ground: the tide's track, the damp stain where the wake boiled away, the burst's residue
	float n2 = fbm(q * 1.3 + 7.0);
	float track_t = tide_track * smoothstep(track_from - 0.1, track_from + 0.6, q.x) * (1.0 - smoothstep(tide_x - 0.4, tide_x, q.x))
			* (1.0 - smoothstep(tide_half * 0.3, tide_half * 0.85, abs(q.y - src.y) + 0.5 * (n2 - 0.5)))
			* smoothstep(0.35, 0.6, fbm(q * vec2(1.5, 5.0) + 2.0)); // streaks of wet left by the wave
	float stain = damp * (1.0 - smoothstep(wake_r * 0.9, wake_r * 1.6, length(q - src) + 0.35 * (n - 0.5)));
	float rd = length(q - residue_at) + 0.45 * (fbm(q * 2.2 + 4.0) - 0.5);
	float res = residue * (1.0 - smoothstep(residue_r * residue_grow * 0.7, residue_r * residue_grow, rd));
	float wet = max(max(track_t * 0.5, stain), res);
	col = vec3(0.045, 0.055, 0.1);
	a = wet * 0.45;
	float glint = smoothstep(0.6, 0.66, fbm(q * 4.5 + 9.0)) * max(res, stain * 0.6);
	col = mix(col, vec3(0.3, 0.62, 0.74), glint * 0.8);
	a = max(a, glint * 0.85);
	// scorch: the fire wave's track and under the heat patch
	float track_f = fire_track * smoothstep(track_from - 0.1, track_from + 0.6, q.x) * (1.0 - smoothstep(fire_x - 0.4, fire_x, q.x))
			* (1.0 - smoothstep(fire_half * 0.25, fire_half * 0.9, abs(q.y - src.y) + 0.5 * (n2 - 0.5)))
			* smoothstep(0.3, 0.6, fbm(q * vec2(1.5, 4.0) + 5.0)); // scorched streaks
	float pd = length(q - src) + 0.25 * (fbm(q * 3.0) - 0.5);
	float sc = max(track_f * 0.5, scorch * (1.0 - smoothstep(patch_r * 0.9, patch_r * 1.3, pd)));
	col = mix(col, vec3(0.06, 0.04, 0.035), sc * (1.0 - wet * 0.5));
	a = max(a, sc * 0.7);
	// the heat patch: a bed of embers flickering, and its glow on the ground
	float bed = max(heat_patch, ember);
	if (bed > 0.0) {
		float pm = bed * (1.0 - smoothstep(patch_r * 0.7, patch_r * 1.02, pd));
		float emb = fbm(q * 7.0 + vec2(0.0, clock * 0.7));
		float lit = smoothstep(0.42, 0.72, emb) * (0.65 + 0.35 * sin(clock * 9.0 + emb * 23.0)) * (heat_patch + 0.6 * ember);
		vec3 b = mix(vec3(0.09, 0.04, 0.03), lava(0.3 + 0.65 * emb), clamp(lit, 0.0, 1.0));
		float pg = heat_patch * exp(-max(pd - patch_r * 0.7, 0.0) / 0.3) * 0.55;
		col = mix(col, lava(0.5), pg * (1.0 - pm));
		col = mix(col, b, pm);
		a = max(a, max(pm * 0.95, pg));
	}
	// the wake: a puddle with ripples and lace, boiling away
	if (wake > 0.0) {
		float r = length(q - src);
		float edge = wake_r * (0.9 + 0.2 * fbm(normalize(q - src + 0.0001) * 2.0 + 3.0));
		float inside = wake * (1.0 - smoothstep(edge * 0.9, edge, r));
		float f = fbm(q * 5.0 + vec2(clock * 0.3, -clock * 0.2) + boil * vec2(sin(clock * 7.0), cos(clock * 6.0)) * 0.3);
		vec3 w = mix(vec3(0.008, 0.085, 0.23), vec3(0.015, 0.30, 0.52), smoothstep(0.2, 0.8, f));
		w = mix(w, vec3(0.04, 0.62, 0.66), smoothstep(0.55, 0.85, r / edge) * 0.6);
		float ring = 1.0 - smoothstep(0.0, 0.05, abs(fract(r * 6.0 - clock * 1.3) - 0.5) - 0.4);
		w = mix(w, vec3(0.40, 0.90, 0.88), ring * 0.18 * (1.0 - boil) * smoothstep(0.15, 0.6, r / edge));
		float lace = 1.0 - smoothstep(0.0, 0.035, abs(fbm(q * 9.0 + clock * 0.2) - 0.5));
		float rim = smoothstep(0.75, 0.97, r / edge);
		w = mix(w, vec3(0.62, 0.90, 0.94), lace * (0.35 + 0.6 * rim));
		// boiling: bubbles swelling and popping, foam churning
		float bub = cells(q * 9.0, clock * 3.0);
		float bubble_rim = (1.0 - smoothstep(0.0, 0.05, abs(bub))) * boil;
		w = mix(w, vec3(0.92, 0.98, 1.0), clamp(bubble_rim + boil * smoothstep(0.55, 0.7, f) * 0.6, 0.0, 1.0));
		col = mix(col, w, inside);
		a = max(a, inside);
	}
	// the cloud's soft shadow
	float cs = cloud * exp(-pow(length(q - cloud_at) / cloud_r, 2.0) * 1.6) * 0.4;
	col = mix(col, vec3(0.03, 0.035, 0.07), cs * (1.0 - a));
	a = max(a, cs);
	ALBEDO = to_linear(col);
	ALPHA = clamp(a, 0.0, 1.0);
}
