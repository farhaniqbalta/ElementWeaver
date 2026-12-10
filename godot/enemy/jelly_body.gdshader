// Enemy 02 · astral jelly body: a smooth lit mesh (body_mesh.gd), one MultiMesh instance per
// enemy. No glow: the light does the shaping (wet highlight, darker belly, soft wrap light),
// the instance colour is the body colour that tells the type. Eyes are painted on the surface:
// black, with a white iris catchlight and a small white pupil spark. The same shader draws the
// pooled death dissolve with `dying` on (INSTANCE_CUSTOM = seed, 3, push angle, start time).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

#include "res://enemy/jelly_pose.gdshaderinc"

uniform float body_height = 0.74; // the mesh's height, diameters
uniform float eye_size : hint_range(0.05, 0.3) = 0.18; // radians on the body
uniform float eye_spread : hint_range(0.1, 0.8) = 0.36; // radians either side of the front
uniform float eye_height : hint_range(-0.3, 0.5) = 0.12;
uniform float belly_shade : hint_range(0.0, 1.0) = 0.45;
uniform float speckles : hint_range(0.0, 1.0) = 0.5;
uniform float gloss : hint_range(0.0, 1.0) = 0.7;
uniform bool dying = false;
uniform float now; // the pool's clock
uniform float death_seconds = 0.9;

varying vec3 lp; // undeformed local position
varying flat float v_flash;
varying flat float v_seed;
varying flat float v_k; // dissolve progress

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

void fragment() {
	float up = clamp(lp.y / body_height, 0.0, 1.0);
	vec3 base = COLOR.rgb;
	// Darker, richer belly into the ground contact; slightly lighter crown.
	vec3 col = base * mix(1.0 - belly_shade, 1.08, smoothstep(0.02, 0.6, up));
	col = mix(col, col * vec3(0.8, 0.75, 1.1), (1.0 - up) * belly_shade * 0.6);
	// Faint star speckles in the skin (albedo only, they do not glow).
	vec3 sp = lp * 28.0 + v_seed * 7.0;
	vec3 cell = floor(sp);
	float star = step(0.93, jh(cell)) * (1.0 - smoothstep(0.08, 0.22, length(fract(sp) - 0.5)));
	col = mix(col, vec3(1.0), star * speckles * 0.8);
	// Eyes: black ovals on the front, a white iris catchlight and a small white pupil spark.
	vec3 c = vec3(0.0, body_height * 0.42, 0.0);
	vec3 d = normalize(lp - c);
	float blink = step(fract(clock / (3.3 + fract(v_seed * 0.37) * 1.5) + fract(v_seed * 0.71)), 0.035);
	float eye = 0.0;
	float shine = 0.0;
	for (int i = 0; i < 2; i++) {
		float sgn = i == 0 ? -1.0 : 1.0;
		vec3 e = normalize(vec3(sgn * sin(eye_spread), eye_height, cos(eye_spread)));
		vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), e));
		vec3 u = cross(e, r);
		if (dot(d, e) > 0.0) {
			vec2 q = vec2(dot(d, r), dot(d, u)) / eye_size;
			q.y /= mix(1.0, 0.1, blink);
			float o = 1.0 - smoothstep(0.92, 1.0, length(q * vec2(1.15, 0.85)));
			eye = max(eye, o);
			float iris = 1.0 - smoothstep(0.3, 0.38, length(q - vec2(-0.28 * sgn - 0.1, 0.32)));
			float pupil = 1.0 - smoothstep(0.1, 0.16, length(q - vec2(0.22 - 0.1 * sgn, -0.3)));
			shine = max(shine, max(iris, pupil) * o * (1.0 - blink));
		}
	}
	col = mix(col, vec3(1.0), v_flash * 0.6); // the hit flash leaves the eyes black
	col = mix(col, vec3(0.008, 0.008, 0.015), eye);
	col = mix(col, vec3(1.0), shine);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.55, 0.22, gloss), 0.12, eye);
	SPECULAR = 0.5 + 0.3 * gloss;
	EMISSION = vec3(shine * 0.8 + v_flash * 0.2 * (1.0 - eye)); // catchlights stay white under the cool light
	// Soft light inside the jelly (a little light seems to pass through the thin rim).
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += base * rim * 0.06 * (1.0 - eye);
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
