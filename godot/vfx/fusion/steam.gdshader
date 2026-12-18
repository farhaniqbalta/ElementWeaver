// Source: ElementWeaver-Visual-Experiment lab/spikes/fusion-02-steam (branch claude/brave-einstein-dm88aq).
// Fusion 02 · a puff of steam facing the camera: a soft billow with a lumpy edge, lit from above in three soft tones
// (white, pale blue-grey, blue-grey shadow underneath), thinning away from its edge as it dissipates. Per instance
// (MultiMesh custom data): x seed, y thin (0 whole, 1 gone), z warm (an orange glow from inside or below: the heat
// patch, the vent's fire), w opacity. The quad's scale is its size. Pulled toward the camera by half its size so the
// ground does not cut it off. The instances are drawn far to near (steam_fx.gd sorts them).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform vec3 light = vec3(0.97, 0.985, 1.0);
uniform vec3 mid = vec3(0.8, 0.85, 0.92);
uniform vec3 shade = vec3(0.56, 0.62, 0.75);
uniform vec3 hot = vec3(1.0, 0.56, 0.24);

varying vec4 cust;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p = p * 2.03 + 1.7; a *= 0.5; } return s / 0.9375; }

void vertex() {
	cust = INSTANCE_CUSTOM;
	float s = length(MODEL_MATRIX[0].xyz);
	vec4 center = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	center.z += s * 0.5;
	POSITION = PROJECTION_MATRIX * (center + vec4(VERTEX.xy * s, 0.0, 0.0));
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float seed = cust.x * 37.0;
	float n = fbm(p * 1.7 + seed);
	float lobes = fbm(p * 3.4 - seed * 0.7);
	float body = 1.0 - length(p * vec2(1.0, 1.08)) + (n - 0.5) * 0.65 + (lobes - 0.5) * 0.2;
	float cut = mix(0.04, 0.72, cust.y);
	float a = smoothstep(cut, cut + 0.22, body);
	float lit = p.y * 0.6 + (n - 0.5) * 1.1 + 0.28;
	vec3 col = mix(shade, mid, smoothstep(-0.25, 0.05, lit));
	col = mix(col, light, smoothstep(0.28, 0.5, lit));
	float under = 1.0 - smoothstep(-0.7, 0.5, p.y + (n - 0.5) * 0.6);
	col = mix(col, hot, clamp(cust.z, 0.0, 1.0) * mix(0.35, 0.9, under));
	col += hot * cust.z * 0.25 * smoothstep(0.2, 0.8, body);
	ALBEDO = to_linear(col);
	ALPHA = a * cust.w;
}
