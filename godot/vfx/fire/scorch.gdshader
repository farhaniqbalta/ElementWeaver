// Fire 15 impact mark: a charred patch on the floor with glowing ember cracks that cool over its life.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float age = 0.0;        // seconds since impact
uniform float life = 3.5;       // seconds until fully gone
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p *= 2.03; a *= 0.5; } return s / 0.9375; }

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv) + 0.35 * (fbm(uv * 2.5 + seed) - 0.5);
	float patch = 1.0 - smoothstep(0.55, 1.0, r);
	float fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(life * 0.6, life, age));
	// ember cracks: thin bright veins in the noise, hotter near the centre, cooling with age
	float n = fbm(uv * 4.0 + seed * 3.0);
	float vein = 1.0 - smoothstep(0.0, 0.06, abs(n - 0.5));
	float heat = (1.0 - smoothstep(0.0, life * 0.75, age)) * (1.0 - smoothstep(0.2, 0.85, r));
	float flicker = 0.75 + 0.25 * sin(TIME * 9.0 + n * 20.0);
	vec3 ember = mix(vec3(0.7, 0.12, 0.02), vec3(1.0, 0.55, 0.15), heat) * 2.2 * flicker;
	vec3 charred = vec3(0.035, 0.025, 0.02);
	float glow = vein * heat;
	ALBEDO = mix(charred, ember, glow);
	ALPHA = patch * fade * mix(0.8, 1.0, glow);
}
