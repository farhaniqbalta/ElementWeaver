// Fusion 01 · a soft additive glow facing the camera: the fireball's halo, the flashes, the light hanging over the seam.
// Source: ElementWeaver-Visual-Experiment lab/spikes/fusion-01-magma-seam (branch claude/brave-einstein-dm88aq).
// COLOR.rgb its colour, COLOR.a its strength; the quad's scale is its size (x wide, y tall).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

varying vec4 tint;

void vertex() {
	tint = COLOR;
	vec2 s = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); // a tall scale draws a flame tongue
	vec4 center = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	center.z += max(s.x, s.y) * 0.5; // pulled toward the camera so the ground does not cut it off
	POSITION = PROJECTION_MATRIX * (center + vec4(VERTEX.xy * s, 0.0, 0.0));
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float g = exp(-d * d * 4.0) * (1.0 - smoothstep(0.8, 1.0, d));
	// the hue only: the falloff keeps the lab's size. The overlay is transparent: alpha follows the glow, so its dark
	// corners add none (a box otherwise), and the colour is divided by it so blend_add (x alpha) adds the same light.
	float a = clamp(g * tint.a, 0.0, 1.0);
	ALBEDO = to_linear(tint.rgb) * g * tint.a / max(a, 0.001);
	ALPHA = a;
}
