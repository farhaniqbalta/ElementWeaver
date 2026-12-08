// WD01 riding current: one shallow, cohesive body of water under the feet, in the approved Water skin.
// Bare polar grid: UV.x = angle (0 = forward, local -Z), UV.y = 0 centre .. 1 rim.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://vfx/water/raging/water_skin.gdshaderinc"

uniform float radius = 0.34;
uniform float thick = 0.045;
uniform float grow = 1.0;    // 0..1 forming under the feet
uniform float speed = 0.0;   // 0..1 of peak lunge speed
uniform float settle = 0.0;  // 0..1 spreading out into the pool
uniform float spread = 2.7;  // radius multiplier at full settle (pool radius / sheet radius)
uniform float flow = 0.0;    // ticks
uniform float travel = 0.0;  // units ridden, streams the skin backward
uniform float churn = 0.03;

varying vec3 at;
varying vec3 n_world;
varying float v_rho;
varying float v_front;
varying float v_th;

void vertex() {
	float th = UV.x * TAU;
	float rho = UV.y;
	vec2 d = vec2(sin(th), -cos(th));
	float fwd = max(-d.y, 0.0);
	float back = max(d.y, 0.0);
	float edge = 1.0 + (fbm(vec3(cos(th) * 1.7, sin(th) * 1.7, flow * 0.03)) - 0.5) * 0.35;
	float r = radius * grow * edge * mix(1.0, spread, settle);
	// elongated with speed: a short rounded bow, a longer tapering tail
	vec2 p = d * rho * r;
	p.y *= mix(1.0, 1.0 + 0.15 * speed, fwd) * mix(1.0, 1.0 + 1.1 * speed, back);
	p.x *= 1.0 - 0.15 * speed * (1.0 - settle);
	float dome = thick * sqrt(max(1.0 - rho * rho, 0.0)) * (1.0 - 0.85 * settle) * grow;
	// bow wave: the leading edge piles up and curls around the feet
	float bow = 0.11 * speed * pow(fwd, 1.5) * smoothstep(0.55, 1.0, rho) * (1.0 - settle);
	p += d * bow * 0.6;
	float y = 0.012 + dome + bow;
	float lump = fbm(vec3(p.x * 2.3 - flow * 0.16, y * 3.0, p.y * 2.3 + travel * 2.0)) - 0.5;
	y += lump * churn * 2.0 * (1.0 - settle) * grow;
	VERTEX = vec3(p.x, y, p.y);
	vec3 nrm = normalize(vec3(d.x * rho * 0.6, 1.0, d.y * rho * 0.6) + vec3(d.x, 0.0, d.y) * bow * 6.0);
	NORMAL = nrm;
	at = VERTEX;
	n_world = normalize(MODEL_NORMAL_MATRIX * nrm);
	v_rho = rho;
	v_front = fwd;
	v_th = th;
}

void fragment() {
	float rim_noise = fbm(vec3(cos(v_th) * 4.0, sin(v_th) * 4.0, flow * 0.05));
	if (v_rho > 0.86 + 0.14 * rim_noise) {
		discard;
	}
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// the original UV layout: along the flow (backward from the bow) and across
	vec2 uv = vec2((at.z / max(radius, 0.01)) * 0.9 + travel * 2.2, at.x / max(radius, 0.01) * 0.25 + 0.5);
	float warp = skin_warp(uv, flow);
	float streak = skin_streak(uv, flow, warp);
	float foam_w = smoothstep(0.6, 1.0, v_rho) * (0.35 + 0.6 * v_front * speed) + 0.1;
	vec3 col = water_skin(at, normalize(n_world), eye, warp, streak, foam_w, 0.65, flow, 0.0);
	if (settle > 0.0 && fbm(vec3(at.x * 3.5, flow * 0.05, at.z * 3.5)) < settle * 0.95) {
		discard;
	}
	ALBEDO = col;
}
