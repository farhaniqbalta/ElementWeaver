// WH01 water bolt in the approved Water skin: a sharp, streamlined liquid bullet. Rounded head at
// the origin, straight taper to a fine point along +Z (the node faces -Z). No wobble.
// UV.x 0 head .. 1 tail point, UV.y around the body.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://vfx/water/raging/water_skin.gdshaderinc"

uniform float body_length = 0.7;
uniform float head_r = 0.12;
uniform float flow = 0.0;  // ticks since launch; the skin streams back along the body

varying vec3 at;
varying vec3 n_world;
varying vec2 v_uv;

void vertex() {
	float u = UV.x;
	float b = UV.y * TAU;
	float cap = 0.1;
	float r;
	float nz;
	if (u < cap) {
		float k = (cap - u) / cap;
		r = head_r * sqrt(max(1.0 - k * k, 0.0));
		nz = -k;
	} else {
		float k = (u - cap) / (1.0 - cap);
		r = head_r * pow(1.0 - k, 1.6);
		nz = head_r / body_length;
	}
	VERTEX = vec3(cos(b) * r, sin(b) * r * 0.9, u * body_length);
	NORMAL = normalize(vec3(cos(b), sin(b), nz));
	at = VERTEX;
	n_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_uv = vec2(u * 1.6, UV.y);
}

void fragment() {
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// streaks travel back along the body (-flow along +u)
	vec2 uv = vec2(v_uv.x + flow * 0.25, v_uv.y);
	float warp = skin_warp(uv, 0.0);
	float streak = skin_streak(uv, 0.0, warp);
	float tail = v_uv.x / 1.6;
	ALBEDO = water_skin(at, normalize(n_world), eye, warp, streak, smoothstep(0.55, 1.0, tail) * 0.5, 0.3 + tail * 0.5, flow, 0.0);
}
