// Ice 01 · clear ice crystal (the shells round the enemies, the spikes, the spires and the shards). Faceted meshes
// with flat normals; each face is shaded by its own normal so the facets read, deep blue inside and pale at the
// glancing rims, with a hard glint off a fixed light, white veins of frost through it and a band of light that
// sweeps across all the ice (`sheen`, world units along +X). COLOR.a fades it; CUSTOM.r is a per-instance seed.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back, shadows_disabled;

#include "res://vfx/fusion/srgb.gdshaderinc"
uniform mat4 to_fx = mat4(1.0); // game: world -> the effect's frame (+X toward the crowd), as the lab's world
uniform float sheen = -100.0;
uniform float sheen_w = 0.7;
uniform float flash = 0.0; // light burst through the ice (the cracking, the shatter)
uniform float crackle = 0.0; // white crack lines spreading through the ice before it shatters
uniform float clock = 0.0;
varying vec3 world;
varying float fade;
varying float seed;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	world = (to_fx * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; // game: in the effect's frame
	fade = COLOR.a;
	seed = INSTANCE_CUSTOM.r;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = abs(dot(n, VIEW));
	float fres = pow(1.0 - facing, 2.2);
	vec3 L = normalize((VIEW_MATRIX * vec4(-0.35, 0.85, 0.4, 0.0)).xyz);
	float spec = pow(max(dot(reflect(-VIEW, n), L), 0.0), 28.0);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float lit = 0.5 + 0.5 * dot(wn, normalize(vec3(-0.3, 1.0, 0.35)));
	float face = hash(floor(wn.xz * 3.7 + wn.y * 2.1) + seed * 17.0); // each facet a slightly different tone
	vec3 deep = vec3(0.06, 0.24, 0.52);
	vec3 pale = vec3(0.6, 0.86, 1.0);
	vec3 col = mix(deep, pale, clamp(0.25 + 0.55 * lit + 0.2 * face + 0.6 * fres, 0.0, 1.0));
	// veins of white frost frozen into it
	vec2 q = world.xz * 4.0 + world.y * vec2(2.3, -1.7) + seed * 9.0;
	float vein = 1.0 - smoothstep(0.0, 0.05, abs(vnoise(q) - 0.5));
	col += vec3(0.75, 0.9, 1.0) * vein * 0.35;
	// cracks running through it before it shatters
	float cr = 1.0 - smoothstep(0.0, 0.03, abs(vnoise(q * 1.7 + 4.0) - 0.5));
	col += vec3(0.9, 0.97, 1.0) * cr * crackle * 1.4;
	col += vec3(1.0) * spec * 1.3;
	float band = exp(-pow((world.x + 0.35 * world.y - sheen) / sheen_w, 2.0));
	col += vec3(0.75, 0.92, 1.0) * band * (0.7 + 0.8 * fres);
	col += vec3(0.6, 0.85, 1.0) * flash;
	ALBEDO = to_linear(col); // game: the lab's sRGB colour, for the Mobile renderer
	ALPHA = clamp((0.4 + 0.5 * fres + 0.45 * spec + 0.25 * band + 0.2 * vein + cr * crackle * 0.4 + flash * 0.3) * fade, 0.0, 1.0);
}
