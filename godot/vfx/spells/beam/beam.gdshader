// Water 23 · the pressure beam's light: an additive tube round the thin water sheath. Brightest where the tube faces
// the eye (its middle on screen): a white-hot core line, an aqua halo, streaks racing down the beam. UV.x runs from the
// orb (0) to the ground (1); COLOR.a scales the strength.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

#include "res://vfx/spells/sphere/noise.gdshaderinc"
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform float flow = 0.0; // ticks
uniform float strength = 1.0;

varying vec3 n_view;

void vertex() {
	n_view = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float f = abs(dot(normalize(n_view), normalize(VIEW)));
	float streak = fbm(vec3(UV.x * 9.0 - flow * 0.9, UV.y * 3.0, flow * 0.05));
	float core = smoothstep(0.86, 0.97, f);
	float halo = pow(f, 2.6) * (0.65 + 0.7 * streak);
	vec3 col = mix(vec3(0.15, 0.75, 1.0), vec3(0.85, 0.98, 1.0), smoothstep(0.55, 0.9, f));
	col = mix(col, vec3(1.0), core);
	// game (as M6.5b's glows): the overlay is transparent, so alpha follows the light and the colour is divided by it
	// (blend_add x alpha adds the same light); the hues are linearised for the Mobile renderer
	vec3 lit = to_linear(col) * clamp((halo + core * 1.4) * strength * COLOR.a, 0.0, 1.0);
	float a = clamp(max(lit.r, max(lit.g, lit.b)), 0.0, 1.0);
	ALBEDO = lit / max(a, 0.001);
	ALPHA = a;
}
