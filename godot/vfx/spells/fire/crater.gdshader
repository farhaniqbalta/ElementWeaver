// Fire 23 · the scorch on the floor (blended over it), from Earth 22's crater: no rock struck, so there is no lip of
// churned earth; a burnt-black heart where the fireball burst and a scorched ring torn into radial blast streaks out
// to the scar's edge. Drawn on a plane centred on the impact; lengths in metres. `open` 0 hides it, 1 shows it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float open = 0.0;
uniform float bowl = 1.6; // the crater's radius
uniform float scar = 3.8; // the scorched ring's radius
uniform float seed = 0.0;
uniform float lip_amount = 0.0; // Earth 22's lip of churned earth; none for fire
#include "res://vfx/fusion/srgb.gdshaderinc"
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p *= 2.03; a *= 0.5; } return s / 0.9375; }

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 q = world.xz;
	float r = length(q);
	float ang = atan(q.y, q.x);
	float ragged = 0.5 * (fbm(q * 1.4 + seed) - 0.5);
	// radial blast streaks: angular noise stretched outward
	float streak = fbm(vec2(ang * 7.0 + seed, r * 0.35));
	float burnt = (1.0 - smoothstep(scar * 0.55, scar, r + ragged * 2.0 - (streak - 0.5) * 1.8)) * (0.55 + 0.45 * streak);
	float pit = 1.0 - smoothstep(bowl * 0.92, bowl * 1.04, r + ragged * 0.4);
	// the bowl: darkest at its wall, a lip of churned earth just outside it
	float wall = smoothstep(bowl * 0.35, bowl, r) * pit;
	float lip = lip_amount * exp(-pow((r - bowl * 1.08) / (bowl * 0.09), 2.0)) * (0.6 + 0.4 * fbm(q * 5.0));
	vec3 charred = vec3(0.035, 0.03, 0.035);
	vec3 col = mix(charred, vec3(0.012, 0.008, 0.01), wall);
	col = mix(col, vec3(0.2, 0.16, 0.14), lip * 0.7);
	float a = max(max(burnt * 0.82, pit * 0.97), lip * 0.8);
	ALBEDO = to_linear(col); // game: the lab's sRGB colour, for the Mobile renderer
	ALPHA = a * open;
}
