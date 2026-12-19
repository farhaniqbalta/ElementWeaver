// Lightning 06 · the burn the javelin leaves on the ground: a dark scorch round where it struck, with a glassy sheen of
// fused sand (a pale lemon glint) that cools. World metres; drawn over the ground with alpha.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec2 at = vec2(6.4, 0.0);
uniform float radius = 1.0;
uniform float amount = 0.0; // 0 none, 1 burnt
uniform float heat = 0.0; // the glassy glint, cooling
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p *= 2.03; a *= 0.5; } return s / 0.9375; }

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = world.xz - at;
	float r = length(q) / max(radius, 0.001);
	float n = fbm(world.xz * 2.2);
	float burn = amount * (1.0 - smoothstep(0.3, 1.0, r + 0.6 * (n - 0.5)));
	vec3 col = mix(vec3(0.05, 0.045, 0.06), vec3(0.02, 0.02, 0.03), smoothstep(0.0, 0.5, 1.0 - r));
	float glass = smoothstep(0.62, 0.7, fbm(world.xz * 6.0 + 3.0)) * (1.0 - smoothstep(0.2, 0.7, r));
	col = mix(col, vec3(0.55, 0.53, 0.38), glass * (0.25 + 0.75 * heat) * amount);
	ALBEDO = col;
	ALPHA = clamp(burn * 0.62, 0.0, 1.0);
}
