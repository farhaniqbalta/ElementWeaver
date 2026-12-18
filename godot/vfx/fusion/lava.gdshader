// Fusion 01 · molten rock in the air: the lava bubbles that swell and pop on the seam, the spatter they throw, the vent's
// Source: ElementWeaver-Visual-Experiment lab/spikes/fusion-01-magma-seam (branch claude/brave-einstein-dm88aq).
// fountain and the fireballs. Per instance (MultiMesh custom data): x heat (1 white-gold, 0 dark), y seed. Bright at
// the rim, dark crust spots as it cools. Earth 22's lava ramp.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

varying float heat;
varying float seed;
varying vec3 here;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), u.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), u.x), u.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), u.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

vec3 lava(float h) {
	vec3 c = mix(vec3(0.35, 0.03, 0.01), vec3(0.85, 0.2, 0.03), smoothstep(0.0, 0.35, h));
	c = mix(c, vec3(1.0, 0.55, 0.12), smoothstep(0.3, 0.7, h));
	return mix(c, vec3(1.0, 0.88, 0.6), smoothstep(0.75, 1.0, h));
}

void vertex() {
	heat = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y * 50.0;
	here = VERTEX * 6.0 + seed;
}

void fragment() {
	float n = vnoise(here) * 0.6 + vnoise(here * 2.3) * 0.4;
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	float h = heat * (0.55 + 0.5 * n) + 0.25 * rim * heat;
	vec3 c = lava(h);
	float spot = smoothstep(0.55, 0.7, n) * (1.0 - heat * 0.8);
	ALBEDO = to_linear(mix(c, vec3(0.1, 0.05, 0.04), spot));
}
