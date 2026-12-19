// Fire 24 · the compressed star: fire crushed into a point of light, drawn as light rather than flame. A camera-facing
// quad (added over the frame): a white-hot pinpoint, a warm inner glow, a soft orange halo, four long rays and four
// short ones turning slowly, and a twinkle. `glow` scales it all; `flare` swells the glow and the rays for a pop.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

#include "res://vfx/fusion/srgb.gdshaderinc"
uniform float size = 1.0; // metres across the quad
uniform float glow = 1.0;
uniform float flare = 0.0;
uniform float spin = 0.0;
uniform float clock = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(size, 0, 0, 0), vec4(0, size, 0, 0), vec4(0, 0, size, 0), vec4(0, 0, 0, 1));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float twinkle = 0.82 + 0.18 * sin(clock * 23.0) * sin(clock * 13.7 + 1.3);
	float swell = 1.0 + flare;
	float core = exp(-r * r / (0.0016 * swell));
	float inner = exp(-r * r / (0.01 * swell));
	float halo = exp(-r / (0.11 * swell));
	float far = exp(-r / (0.32 * swell)) * 0.3;
	float c = cos(spin), s = sin(spin);
	vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	float len = 2.0 / swell;
	float rays = exp(-abs(q.y) * 110.0) * exp(-abs(q.x) * len) + exp(-abs(q.x) * 110.0) * exp(-abs(q.y) * len);
	vec2 d = vec2(0.7071 * (q.x - q.y), 0.7071 * (q.x + q.y));
	rays += 0.45 * (exp(-abs(d.y) * 150.0) * exp(-abs(d.x) * len * 2.4) + exp(-abs(d.x) * 150.0) * exp(-abs(d.y) * len * 2.4));
	vec3 col = vec3(1.0) * core * 1.6 + vec3(1.0, 0.93, 0.72) * inner + vec3(1.0, 0.58, 0.2) * halo * 0.75
			+ vec3(1.0, 0.38, 0.1) * far + vec3(1.0, 0.86, 0.62) * rays * 0.85 * twinkle;
	// game (as M6.5b's glow.gdshader): the overlay is transparent, so alpha follows the light and the colour is divided by
	// it (blend_add x alpha adds the same light); the hues are linearised for the Mobile renderer
	vec3 lit = to_linear(col) * glow * (1.0 - smoothstep(0.8, 1.0, r));
	float a = clamp(max(lit.r, max(lit.g, lit.b)), 0.0, 1.0);
	ALBEDO = lit / max(a, 0.001);
	ALPHA = a;
}
