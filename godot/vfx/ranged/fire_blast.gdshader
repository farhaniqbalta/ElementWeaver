// Fire 22's blasts (lab fire-22-full-blasts/blasts_fx.gd _blast, _burst, _gather, _column) placed on the GPU: each
// instance is one flame tongue, drawn additively into the game's flame density buffer like flame.gdshader. The
// instance transform carries the tongue's fixed parameters (the node sits at the origin), INSTANCE_CUSTOM.a its kind:
// 0 body streak, 1 head, 2 burst, 3 gathering ball, 4 the column drawn up for the torrent.
// The blast runs straight in its frame (origin, dir): +X down the shot, +Z the caster's right, 1 unit = 64 px.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fire/tongue.gdshaderinc"

// The lab (Compatibility) used 0.06; the game renders Mobile, whose buffer stores density through the sRGB curve, so
// low densities come out far brighter: 0.06 saturated the blasts to white slabs. 0.012 matches the lab by eye.
uniform float gain = 0.012;
uniform float clock = 0.0; // seconds of game time
uniform float t = 0.0; // ticks of game time
uniform vec3 origin;
uniform vec2 dir = vec2(1.0, 0.0);
uniform float head = 0.0; // where the head would be (it runs on after landing, so the body pours in), units
uniform float land = 1e6; // where the head stopped, units
uniform float body = 2.0; // the body's length behind the head, units
uniform float w0 = 0.72; // body and head widths, units
uniform float w1 = 0.95;
uniform float flown = 0.0; // ticks since the launch
uniform float age = -1.0; // ticks since the landing, < 0 in flight
uniform float erode = 0.0;
uniform float torrent = 0.0;
uniform vec3 hand = vec3(0.3, 0.55, 0.0); // the gathering ball, in the frame
uniform float gather = 0.0; // its radius, units
uniform float draw_up = 0.0; // the torrent's windup, 0 .. 1

const vec3 UP = vec3(0.0, 1.0, 0.0);

vec3 rot(vec3 v) {
	return vec3(dir.x, 0.0, dir.y) * v.x + UP * v.y + vec3(-dir.y, 0.0, dir.x) * v.z;
}

vec3 along(float s) {
	float x = clamp(head - body * (1.0 - s), 0.0, land);
	float y = mix(hand.y, mix(0.38, 0.46, torrent), smoothstep(0.0, 1.5, x)) + mix(0.07, 0.05, torrent) * sin(3.14159 * clamp(x / 4.0, 0.0, 1.0));
	return vec3(x, y, 0.0);
}

float width(float s) {
	return w0 * pow(smoothstep(0.0, 0.4, s), 0.6) + (w1 - w0) * smoothstep(0.6, 0.85, s) + 0.06;
}

void vertex() {
	vec3 m0 = MODEL_MATRIX[0].xyz, m1 = MODEL_MATRIX[1].xyz;
	float m2 = MODEL_MATRIX[2].x;
	int kind = int(INSTANCE_CUSTOM.a + 0.5);
	vec3 p = vec3(0.0), d = vec3(1.0, 0.0, 0.0);
	float len = 0.0, wid = 0.0, life = 0.0, heat = 1.0, seed = 0.0, op = 0.0;
	if (kind == 0 && flown >= 0.0) {
		float s = fract(m0.x - flown * 0.045 * m2);
		vec3 tip = along(1.0);
		float span = max(distance(tip, along(0.0)), 0.05);
		vec3 ahead = along(min(s + 0.03, 1.0)) - along(max(s - 0.03, 0.0));
		d = length(ahead) > 0.004 ? normalize(ahead) : vec3(1.0, 0.0, 0.0);
		float w = width(s);
		vec3 side = normalize(cross(d, UP));
		vec3 over = normalize(cross(side, d));
		float phi = m0.z + torrent * (s * 7.0 - t * 0.12);
		p = along(s) + (side * cos(phi) + over * sin(phi) * 0.6) * m0.y * w * 0.5;
		len = m1.x * span * 0.55 + w * 0.5;
		wid = w * m1.y;
		op = smoothstep(0.0, 0.08, s) * (1.0 - smoothstep(0.9, 1.0, s)) * (1.0 - erode) * 0.74;
		heat = mix(0.5, 1.0, s) * (1.0 - 0.45 * m0.y);
		life = (1.0 - smoothstep(0.0, 0.5, s)) * 0.4 + m0.y * 0.25 + erode * 0.6;
		seed = m1.z;
	} else if (kind == 1 && flown >= 0.0) { // the bright head that leads it
		vec3 tip = along(1.0);
		vec3 back = tip - along(0.9);
		d = length(back) > 0.004 ? normalize(back) : vec3(1.0, 0.0, 0.0);
		p = tip - d * w1 * 0.18 + m0 * w1 * 0.32;
		len = w1 * m1.x;
		wid = w1 * m1.y;
		life = 0.05 + 0.3 * fract(m1.z + t * 0.04) + erode * 0.7;
		seed = m1.z;
		op = 1.0 - erode;
	} else if (kind == 2 && age >= 0.0) { // where it strikes: long tongues thrown forward and up
		float a = age / 60.0;
		life = a / m2;
		vec3 c = vec3(land, mix(0.3, 0.35, torrent), 0.0);
		p = c + m0 * m1.x * (1.0 - exp(-5.0 * a)) / 5.0 + UP * a * 0.8;
		d = m0 * m1.x * exp(-5.0 * a) + UP * 0.8;
		len = m1.y * (1.6 + a * 2.0);
		wid = m1.y * 0.75;
		heat = 1.0 - 0.5 * life;
		seed = m1.z;
		op = life < 1.0 ? 1.0 : 0.0;
	} else if (kind == 3 && gather > 0.01) { // a ball of fire gathering in the palm
		float spin = t * 0.25 + m1.z * 6.28318;
		d = vec3(cos(spin), 0.6, sin(spin));
		p = hand + m0 * gather * 0.6;
		len = gather * m1.x * 1.6;
		wid = gather * m1.y * 1.6;
		life = 0.1 + 0.3 * m1.z;
		seed = m1.z;
		op = 1.0;
	} else if (kind == 4 && draw_up > 0.0 && draw_up < 1.0) { // fire drawn up out of the ground into the hands
		vec3 source = vec3(1.25, 0.0, 0.0);
		vec3 top = hand - vec3(0.1, 0.0, 0.0);
		vec3 mid = mix(source, top, 0.5) + vec3(0.15, 0.85, 0.0);
		float u = fract(m0.x + t * 0.07);
		float s = mix(smoothstep(0.6, 0.95, draw_up), smoothstep(0.0, 0.3, draw_up), u);
		p = mix(mix(source, mid, s), mix(mid, top, s), s);
		float s2 = s + 0.03;
		d = normalize(mix(mix(source, mid, s2), mix(mid, top, s2), s2) - p);
		float w = mix(0.6, 0.34, s);
		vec3 side = normalize(cross(d, vec3(0.0, 0.0, 1.0)));
		p += (side * cos(m0.z) + vec3(0.0, 0.0, 1.0) * sin(m0.z)) * m0.y * w * 0.5;
		len = 0.5;
		wid = w * 0.55;
		life = 0.1 + 0.3 * m0.y;
		heat = mix(0.8, 1.0, s);
		seed = m1.x;
		op = smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.85, 1.0, u));
	}
	cust = vec4(clamp(life, 0.0, 0.97), clamp(heat, 0.0, 1.0), seed, 0.0);
	opacity = clamp(op, 0.0, 1.0);
	if (op <= 0.01) {
		POSITION = vec4(0.0, 0.0, 0.0, 1.0); // a point: nothing drawn
	} else {
		vec3 dw = normalize(rot(d));
		vec3 side = normalize(cross(dw, abs(dw.y) < 0.95 ? UP : vec3(1.0, 0.0, 0.0)));
		mat4 m = mat4(vec4(dw * len, 0.0), vec4(side * wid, 0.0), vec4(cross(dw, side), 0.0), vec4(origin + rot(p), 1.0));
		tongue_vertex(m, VIEW_MATRIX, PROJECTION_MATRIX, VERTEX, POSITION);
	}
}

void fragment() {
	float dens = tongue_density(UV, clock, cust.r, cust.b) * opacity * gain;
	ALBEDO = vec3(dens, dens * cust.g, 0.0);
	ALPHA = 1.0;
}
