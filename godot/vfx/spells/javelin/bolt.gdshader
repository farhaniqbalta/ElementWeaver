// Lightning 06 · the approved Lightning 01 Static Verdict stroke on a 3D ribbon: a white-hot core inside a lemon band
// and a wide, faint lemon halo, drawn additively. javelin_fx.gd builds the ribbons each tick from midpoint-displacement
// paths (the bolts, their branches, the javelin, the arcs wrapping it, the ground discharge, the fulgurite cracks and
// the shock rings), facing the camera or lying flat on the ground. UV.y runs across the ribbon from -1 to 1, which is
// 3.5 core widths each side. COLOR.r is the brightness (the bolt's flicker), COLOR.g the heat (the halo pushed toward
// white: the hottest moments and fresh cracks).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform vec3 core_col = vec3(1.0, 1.0, 0.97);
uniform vec3 halo_col = vec3(1.0, 0.95, 0.45); // cool lemon, not fire's orange or water's blue

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float x = abs(UV.y) * 3.5; // in core widths
	float core = 1.0 - smoothstep(0.42, 0.62, x);
	float mid = 1.0 - smoothstep(1.1, 1.6, x);
	float wide = 1.0 - smoothstep(1.4, 3.5, x);
	vec3 halo = mix(halo_col, core_col, clamp(tint.g, 0.0, 1.0));
	// game (as M6.4f's fusion glow): the overlay is transparent, so alpha follows the light (its dark parts add none,
	// a box otherwise) and the colour is divided by it so blend_add (x alpha) adds the same light; the lab's colours are
	// sRGB as written in Compatibility, so their hues go through to_linear for the Mobile renderer (the falloffs stay as drawn).
	vec3 light = (to_linear(core_col) * core * 0.95 + to_linear(halo) * (mid * 0.45 + wide * 0.2)) * tint.r;
	float a = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
	ALBEDO = light / max(a, 0.001);
	ALPHA = a;
}
