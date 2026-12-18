// Source: ElementWeaver-Visual-Experiment lab/spikes/fusion-03-mud-trench (branch claude/brave-einstein-dm88aq).
// Fusion 03 · mud in the air and on the trench: the gloopy bubbles that swell and pop, the clumps and spatter they
// throw, the gush along the crack as it splits open, the splashes at the enemies' feet. Per instance (MultiMesh custom
// data): x wet (1 fresh, glossy wet mud; 0 a muddy-water drop, paler and greyer), y seed. Lit by a fixed light from
// above, with a cool sky glint on the wet top, lumpy shading, and darker flecks of grit.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

varying float wet;
varying float seed;
varying vec3 here;
varying vec3 nrm;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), u.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), u.x), u.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), u.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

void vertex() {
	wet = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y * 50.0;
	here = VERTEX * 5.0 + seed;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n = vnoise(here) * 0.6 + vnoise(here * 2.4) * 0.4;
	vec3 sun = normalize(vec3(-0.4, 1.0, 0.35));
	float lit = clamp(dot(nrm, sun) * 0.5 + 0.5 + 0.25 * (n - 0.5), 0.0, 1.0);
	vec3 mud = mix(vec3(0.1, 0.065, 0.04), vec3(0.4, 0.28, 0.16), smoothstep(0.15, 0.95, lit));
	vec3 water = mix(vec3(0.16, 0.14, 0.11), vec3(0.47, 0.42, 0.33), smoothstep(0.2, 1.0, lit));
	vec3 c = mix(water, mud, wet);
	c = mix(c, c * 0.85, smoothstep(0.6, 0.75, n) * wet); // grit
	// the wet glint: a soft cool highlight on the top, sharper on the drops
	float glint = smoothstep(mix(0.9, 0.93, wet), 0.99, dot(nrm, normalize(sun + vec3(0.0, 0.4, 0.6))) + 0.04 * (n - 0.5));
	c = mix(c, vec3(0.66, 0.68, 0.74), glint * mix(0.8, 0.45, wet));
	ALBEDO = to_linear(c);
}
