// Enemy 04 · starry jelly: the owner's pick from Enemy 03's mockups, look A (starry depth) with
// the middle 70% opaque. Defaults below are that look. Astral layers, each 0 = off:
// inner_night (a darker sky seen through the skin), inner_stars (stars at two depths inside,
// they shift with the view), nebula (a slow cloud of a lighter second colour inside),
// iridescence (soap-bubble hue shift at the edges, lit, not emissive), twinkle (a few stars
// sparkle briefly), crown_star (a small star painted on the peak), galaxy_band, moon_dust.
// Base: Enemy 02 · astral jelly body: a smooth lit mesh (body_mesh.gd), one MultiMesh instance per
// enemy. No glow: the light does the shaping (wet highlight, darker belly, soft wrap light),
// the instance colour is the body colour that tells the type. Eyes are painted on the surface:
// black, with a white iris catchlight and a small white pupil spark. The same shader draws the
// pooled death dissolve with `dying` on (INSTANCE_CUSTOM = seed, 3, push angle, start time).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back, blend_mix, depth_draw_always;

#include "res://enemy/jelly_pose.gdshaderinc"

uniform float body_height = 0.74; // the mesh's height, diameters
uniform float eye_size : hint_range(0.05, 0.3) = 0.18; // radians on the body
uniform float eye_spread : hint_range(0.1, 0.8) = 0.36; // radians either side of the front
uniform float eye_height : hint_range(-0.3, 0.5) = 0.12;
uniform float belly_shade : hint_range(0.0, 1.0) = 0.45;
uniform float speckles : hint_range(0.0, 1.0) = 0.5;
uniform float gloss : hint_range(0.0, 1.0) = 0.7;
uniform float inner_night : hint_range(0.0, 1.0) = 0.8;
uniform float inner_stars : hint_range(0.0, 1.0) = 1.0;
uniform float nebula : hint_range(0.0, 1.0) = 0.0;
uniform float iridescence : hint_range(0.0, 1.0) = 0.0;
uniform float twinkle : hint_range(0.0, 1.0) = 0.0;
uniform float crown_star : hint_range(0.0, 1.0) = 0.0;
uniform float galaxy_band : hint_range(0.0, 1.0) = 0.0; // a hazy Milky Way band across the body
uniform float moon_dust : hint_range(0.0, 1.0) = 0.0; // fine glitter in the skin that flickers
uniform float opacity : hint_range(0.5, 1.0) = 0.7; // the thick middle; edges, eyes and stars stay solid
uniform bool dying = false;
uniform float snow = 0.0; // M6.5d: Absolute Zero's snow turns the bodies snow white (the lab stage's SNOW_WHITE, linear)
uniform float now; // the pool's clock
uniform float death_seconds = 0.9;

varying vec3 lp; // undeformed local position
varying flat float v_flash;
varying flat float v_seed;
varying flat float v_k; // dissolve progress
varying flat vec3 v_view; // towards the camera, local frame

float jh(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float jnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(jh(i), jh(i + vec3(1, 0, 0)), f.x), mix(jh(i + vec3(0, 1, 0)), jh(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(jh(i + vec3(0, 0, 1)), jh(i + vec3(1, 0, 1)), f.x), mix(jh(i + vec3(0, 1, 1)), jh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
	v_view = normalize(transpose(mat3(MODEL_MATRIX)) * INV_VIEW_MATRIX[2].xyz); // orthographic: one direction
	v_seed = INSTANCE_CUSTOM.x;
	float lift;
	vec2 scale;
	float skew;
	vec3 dir;
	float deform;
	float recoil;
	if (dying) {
		v_k = clamp((now - INSTANCE_CUSTOM.w) / death_seconds, 0.0, 1.0);
		v_flash = 0.5 * (1.0 - smoothstep(0.0, 0.15, v_k));
		float swell = 1.0 + 0.18 * v_k;
		vec3 push = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(cos(INSTANCE_CUSTOM.z), 0.0, sin(INSTANCE_CUSTOM.z)));
		VERTEX = VERTEX * vec3(swell, swell * (1.0 - 0.15 * v_k), swell) + push * v_k * 0.15 + vec3(0.0, 0.1 * v_k, 0.0);
		if (INSTANCE_CUSTOM.y < 3.0 || v_k >= 1.0) {
			VERTEX = vec3(0.0); // free or finished slot
		}
	} else {
		v_k = 0.0;
		jelly_pose(INSTANCE_CUSTOM, MODEL_MATRIX, lift, scale, skew, dir, deform, v_flash, recoil);
		VERTEX = jelly_apply(VERTEX, lift, scale, skew, dir, deform, recoil);
		NORMAL = normalize(NORMAL * vec3(1.0 / scale.x, 1.0 / scale.y, 1.0 / scale.x));
	}
}

// Stars in a 3D cell grid around p: brightness 0..1, and a per-star random for twinkling.
vec2 star_field(vec3 p, float threshold) {
	vec3 cell = floor(p);
	float h = jh(cell);
	vec3 at = vec3(jh(cell + 17.0), jh(cell + 31.0), jh(cell + 47.0)) * 0.6 + 0.2;
	float r = length(fract(p) - at);
	float s = step(threshold, h) * ((1.0 - smoothstep(0.05, 0.12, r)) + 0.3 * (1.0 - smoothstep(0.12, 0.3, r)));
	return vec2(s, jh(cell + 71.0));
}

void fragment() {
	float up = clamp(lp.y / body_height, 0.0, 1.0);
	vec3 base = COLOR.rgb;
	// Darker, richer belly into the ground contact; slightly lighter crown.
	vec3 col = base * mix(1.0 - belly_shade, 1.08, smoothstep(0.02, 0.6, up));
	col = mix(col, col * vec3(0.8, 0.75, 1.1), (1.0 - up) * belly_shade * 0.6);
	// Eyes first, so the astral layers can keep a skin-coloured ring around them.
	vec3 c = vec3(0.0, body_height * 0.42, 0.0);
	vec3 d = normalize(lp - c);
	float blink = step(fract(clock / (3.3 + fract(v_seed * 0.37) * 1.5) + fract(v_seed * 0.71)), 0.035);
	float eye = 0.0;
	float shine = 0.0;
	float ring = 0.0;
	for (int i = 0; i < 2; i++) {
		float sgn = i == 0 ? -1.0 : 1.0;
		vec3 e = normalize(vec3(sgn * sin(eye_spread), eye_height, cos(eye_spread)));
		vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), e));
		vec3 u = cross(e, r);
		if (dot(d, e) > 0.0) {
			vec2 q = vec2(dot(d, r), dot(d, u)) / eye_size;
			ring = max(ring, 1.0 - smoothstep(1.2, 2.0, length(q * vec2(1.15, 0.85))));
			q.y /= mix(1.0, 0.1, blink);
			float o = 1.0 - smoothstep(0.92, 1.0, length(q * vec2(1.15, 0.85)));
			eye = max(eye, o);
			float iris = 1.0 - smoothstep(0.3, 0.38, length(q - vec2(-0.28 * sgn - 0.1, 0.32)));
			float pupil = 1.0 - smoothstep(0.1, 0.16, length(q - vec2(0.22 - 0.1 * sgn, -0.3)));
			shine = max(shine, max(iris, pupil) * o * (1.0 - blink));
		}
	}
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - ndv;
	float sparkle = 0.0;
	// Night inside: the thick middle (facing the camera) looks into a deeper sky.
	float thick = smoothstep(0.25, 0.95, ndv) * (1.0 - ring * 0.85);
	vec3 deep = base * 0.28 + vec3(0.02, 0.01, 0.05);
	col = mix(col, deep, thick * inner_night * 0.75);
	// Nebula: a slow lighter cloud inside, seen through the skin.
	vec3 pin = lp - v_view * 0.16;
	float cloud = jnoise(pin * 2.6 + vec3(0.0, clock * 0.12, v_seed * 3.0)) * 0.7 + jnoise(pin * 6.0 - vec3(clock * 0.08, 0.0, 0.0)) * 0.3;
	vec3 haze = mix(base * 1.5, vec3(1.0, 0.8, 0.96), 0.45);
	col = mix(col, haze, smoothstep(0.38, 0.78, cloud) * smoothstep(0.1, 0.8, ndv) * (1.0 - ring * 0.8) * nebula * 0.65);
	// Milky Way: a tilted hazy band through the body with denser small stars in it.
	vec3 bd = normalize(lp - vec3(0.0, body_height * 0.45, 0.0));
	float band = exp(-pow(dot(bd, normalize(vec3(0.55, 1.0, -0.25))) / 0.22, 2.0)) * (1.0 - ring * 0.9);
	col = mix(col, mix(base * 1.4, vec3(1.0, 0.92, 1.0), 0.5), band * galaxy_band * 0.55);
	vec2 sb = star_field((lp - v_view * 0.1) * 40.0 + v_seed * 3.0, 0.75);
	col = mix(col, vec3(1.0), sb.x * band * galaxy_band);
	// Stars at two depths below the surface: they slide against the skin as it turns.
	vec2 s1 = star_field((lp - v_view * 0.08) * 9.0 + v_seed * 5.0, 0.76);
	vec2 s2 = star_field((lp - v_view * 0.2) * 19.0 + v_seed * 9.0, 0.84);
	float stars = max(s1.x, s2.x * 0.7) * (0.35 + 0.65 * thick) * (1.0 - ring);
	float tw = pow(max(sin(clock * (2.0 + s1.y * 3.0) + s1.y * TAU * 7.0), 0.0), 12.0) * step(0.45, s1.y);
	// Moon dust: fine glitter that flickers as the jelly breathes.
	vec2 gd = star_field(lp * 60.0 + v_seed * 11.0, 0.7);
	float dust = gd.x * pow(max(sin(clock * 3.0 + gd.y * 40.0), 0.0), 6.0) * (0.3 + 0.7 * ndv) * (1.0 - ring) * moon_dust;
	sparkle = s1.x * tw * twinkle * (1.0 - ring);
	col = mix(col, vec3(1.0, 0.97, 1.0), clamp(stars * inner_stars + sparkle + dust, 0.0, 1.0));
	// Edge shimmer: hue shifts through pink, violet and mint as the skin curves away.
	vec3 iri = 0.6 + 0.4 * cos(TAU * (rim * 1.3 + vec3(0.0, 0.42, 0.25)));
	col = mix(col, col * 0.55 + iri * 0.6, pow(rim, 1.6) * iridescence);
	// Crown star: a small five-point star painted on the peak.
	vec2 cp = lp.xz / 0.11;
	float ca = atan(cp.y, cp.x);
	float cr = length(cp);
	float arm = 0.55 + 0.45 * pow(abs(cos(2.5 * ca)), 3.0);
	float crown = (1.0 - smoothstep(arm - 0.08, arm, cr)) * smoothstep(0.86, 0.93, up) * crown_star;
	col = mix(col, vec3(1.0, 0.97, 0.92), crown);
	col = mix(col, vec3(1.0), v_flash * 0.6); // the hit flash leaves the eyes black
	col = mix(col, vec3(0.008, 0.008, 0.015), eye);
	col = mix(col, vec3(1.0), shine);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.55, 0.22, gloss), 0.12, eye);
	SPECULAR = 0.5 + 0.3 * gloss;
	EMISSION = vec3(shine * 0.8 + v_flash * 0.2 * (1.0 - eye)) + vec3(sparkle * 0.6 + dust * 0.5 + crown * 0.25);
	EMISSION += base * pow(rim, 3.0) * 0.06 * (1.0 - eye);
	ALBEDO = mix(ALBEDO, vec3(0.89, 0.93, 1.0), snow * (1.0 - eye));
	EMISSION *= 1.0 - 0.8 * snow;
	// Jelly: the thick middle lets a little of the ground through, the edges stay solid.
	ALPHA = mix(opacity, 1.0, clamp(max(max(pow(rim, 1.5), eye), stars * inner_stars + crown), 0.0, 1.0));
	if (dying) {
		float n = jnoise(lp * 9.0 + v_seed) * 0.65 + jnoise(lp * 21.0 + v_seed * 2.0) * 0.35;
		float edge = v_k * 1.15 - 0.05;
		if (n < edge) {
			discard;
		}
		float burn = 1.0 - smoothstep(0.0, 0.06, n - edge);
		ALBEDO = mix(ALBEDO, mix(base, vec3(1.0), 0.6), burn);
		EMISSION += mix(base, vec3(1.0), 0.5) * burn * 0.6;
	}
}
