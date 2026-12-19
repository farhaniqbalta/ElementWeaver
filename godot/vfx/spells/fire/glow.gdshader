// Fire 23 · light on the floor (added over it), from Earth 22's: the fireball's light swelling on the crowd as it
// falls, then the white-hot heart of the scorch, burn lines running out from it (Earth 22's lava cracks, fainter:
// `cracks`) and the ground smouldering in patches across the scar (`smoulder`), cooling with `heat`.
// Lengths in metres, from the impact.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float light = 0.0; // the falling meteor's light
uniform float light_r = 3.0;
uniform vec2 light_at = vec2(0.0); // where it falls, from the impact
uniform float heat = 0.0; // the crater and cracks; 0 before the impact
uniform float bowl = 1.6;
uniform float reach = 0.0; // how far the cracks have run
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform float cracks = 1.0;
uniform float smoulder = 0.0; // the ground glowing in patches across the scar
uniform float scar = 4.0;
#include "res://vfx/fusion/srgb.gdshaderinc"
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p *= 2.03; a *= 0.5; } return s / 0.9375; }

vec3 lava(float h) {
	vec3 c = mix(vec3(0.35, 0.03, 0.01), vec3(0.85, 0.2, 0.03), smoothstep(0.0, 0.35, h));
	c = mix(c, vec3(1.0, 0.55, 0.12), smoothstep(0.3, 0.7, h));
	return mix(c, vec3(1.0, 0.88, 0.6), smoothstep(0.75, 1.0, h));
}

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 q = world.xz;
	float r = length(q);
	float ang = atan(q.y, q.x);
	vec3 col = vec3(0.0);
	// firelight from above, flickering
	float lr = length(q - light_at);
	float flick = 0.85 + 0.15 * sin(clock * 13.0) * sin(clock * 7.3 + 1.0);
	col += vec3(1.0, 0.42, 0.12) * light * flick * (0.65 * exp(-pow(lr / light_r, 2.0)) + 0.35 * exp(-lr / (light_r * 2.5)));
	// the molten floor of the crater, in slow churning cells
	float cells = fbm(q * 2.2 + vec2(clock * 0.3, -clock * 0.2) + seed);
	float pit = 1.0 - smoothstep(bowl * 0.45, bowl * 0.85, r + 0.3 * (fbm(q * 2.0) - 0.5));
	col += lava(heat * (0.55 + 0.6 * cells)) * pit * heat * (0.6 + 0.7 * cells);
	// cracks: jagged lines running out from the crater, splitting as they go, hottest near it
	float n = fbm(vec2(ang * 5.5 + seed, r * 0.9));
	float m = fbm(vec2(ang * 11.0 + seed * 2.0, r * 1.7 + 3.0));
	float line = max(1.0 - smoothstep(0.0, 0.035, abs(n - 0.5)), (1.0 - smoothstep(0.0, 0.025, abs(m - 0.5))) * 0.7);
	float run = (1.0 - smoothstep(reach * 0.75, reach, r)) * smoothstep(bowl * 0.6, bowl * 0.95, r);
	float cool = heat * (1.0 - 0.6 * smoothstep(bowl, reach + 0.01, r));
	float pulse = 0.8 + 0.2 * sin(clock * 4.0 - r * 3.0);
	col += lava(cool) * line * run * cool * 1.6 * pulse * cracks;
	// smouldering patches across the scorched ground, flickering
	float sp = fbm(q * 2.6 + seed * 1.7);
	float spots = smoothstep(0.58, 0.74, sp) * (1.0 - smoothstep(scar * 0.55, scar, r + 0.6 * (fbm(q * 1.3) - 0.5)));
	float flicker = 0.7 + 0.3 * sin(clock * 3.0 + sp * 25.0);
	col += lava(smoulder * (0.45 + 0.55 * sp)) * spots * smoulder * flicker;
	// game (as M6.5b's glow.gdshader): the overlay is transparent, so alpha follows the light and the colour is divided by
	// it (blend_add x alpha adds the same light); the hues are linearised for the Mobile renderer
	vec3 lit = to_linear(col);
	float a = clamp(max(lit.r, max(lit.g, lit.b)), 0.0, 1.0);
	ALBEDO = lit / max(a, 0.001);
	ALPHA = a;
}
