// Lightning 06 · Fusion 01's soft additive glow facing the camera: the javelin's light, the flashes, the sparks, the light
// column at the impact.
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
	// game (as M6.4f's fusion glow): the overlay is transparent, so alpha follows the light (its dark parts add none,
	// a box otherwise) and the colour is divided by it so blend_add (x alpha) adds the same light; the lab's colours are
	// sRGB as written in Compatibility, so their hues go through to_linear for the Mobile renderer (the falloffs stay as drawn).
	vec3 light = to_linear(tint.rgb) * g * tint.a;
	float a = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
	ALBEDO = light / max(a, 0.001);
	ALPHA = a;
}
