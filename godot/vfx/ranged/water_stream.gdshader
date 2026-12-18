// Water 20's streams (lab water-20-ranged-combo/combo_fx.gd _draw_stream, _draw_strands), built on the GPU: a
// fixed tube (UV.x 0 tail .. 1 head, UV.y round it) bent here into the stream's body, in the shot's frame (+X
// down the shot, +Z the caster's right, 1 unit = 64 px). The skin is the approved Water 08 one.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://vfx/water/water_skin.gdshaderinc"

uniform float tail = 0.0; // x of the tail and head, units
uniform float head = 1.0;
uniform float radius = 0.12;
uniform float pour = 0.0; // 0 flowing .. 1 poured into the landing
uniform float bow = 0.0; // Water 20's `arc` (+ bends right, - left, 0 straight)
uniform float reach = 5.0; // where the path comes back onto the line: the target, units
uniform float lift = 0.55; // height at the hand
uniform int mode = 0; // 0 stream, 1 torrent (swells as it twists), 2 a ball gathering in the hand, 3 and 4 the torrent's spiral currents

// Water 20's path bends sideways, (0.2 + 0.07 * distance) * arc at its widest, back onto the line at the target; it
// is fixed to the ground, so the body follows the head's path (no wave)
float arc(float x) {
	return bow * (0.2 + 0.07 * reach) * sin(3.14159 * clamp(x / max(reach, 0.001), 0.0, 1.0));
}

vec3 centre(float u) {
	float x = mix(tail, head, u);
	if (mode == 2) {
		return vec3(x, lift, 0.0);
	}
	float y = mix(lift, 0.32, smoothstep(0.0, 2.5, x));
	float z = arc(x);
	return vec3(x, y, z);
}

float body(float u) {
	if (mode == 2) {
		float x = u * 2.0 - 1.0;
		return radius * sqrt(max(1.0 - x * x, 0.0)) + 0.004;
	}
	float cap = sqrt(max(1.0 - pow(max(u - 0.84, 0.0) / 0.16, 2.0), 0.0));
	float r = (radius * pow(smoothstep(0.0, 0.4, u), 0.6) + radius * 0.45 * smoothstep(0.6, 0.85, u)) * cap;
	if (mode != 0) {
		r *= 1.0 + 0.12 * sin(u * 22.0 - flow * 0.9);
	}
	return max(r * (1.0 - pour * 0.7), 0.012);
}

void vertex() {
	float u = UV.x;
	float ang = UV.y * 6.28318;
	vec3 c = centre(u);
	vec3 ahead = centre(min(u + 0.01, 1.0)) - centre(max(u - 0.01, 0.0));
	vec3 axis = length(ahead) > 1e-5 ? normalize(ahead) : vec3(1.0, 0.0, 0.0);
	vec3 right = normalize(cross(axis, vec3(0.0, 1.0, 0.0)));
	vec3 up = normalize(cross(right, axis));
	vec3 n = right * cos(ang) + up * sin(ang);
	float r = body(u);
	COLOR = vec4(smoothstep(0.88, 1.0, u) * 0.8 + (1.0 - smoothstep(0.0, 0.15, u)) * 0.5, 1.0 - smoothstep(0.0, 0.5, u), 0.0, 1.0);
	if (mode >= 3) { // a thin current wrapping the torrent
		float turn = u * 16.0 - flow * 0.7 + (mode == 4 ? 3.14159 : 0.0);
		c += (right * cos(turn) + up * sin(turn)) * r * 1.02;
		r = 0.035 * smoothstep(0.1, 0.4, u) * (1.0 - smoothstep(0.85, 1.0, u)) + 0.004;
		COLOR = vec4(0.6, 0.2, 0.0, 1.0);
	}
	VERTEX = c + n * r;
	NORMAL = n;
	UV = vec2((u * (head - tail) + tail) * 1.4 - flow * 0.02, UV.y);
	at = VERTEX;
	float lump = fbm(vec3(VERTEX.x * 2.3 - flow * 0.16, VERTEX.y * 3.0, VERTEX.z * 2.3)) - 0.5;
	VERTEX += NORMAL * lump * churn * 2.0;
	n_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
