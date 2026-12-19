// Lightning 06 · the javelin's aura (review 2): a shell round the spear, the same mesh padded, additive. A soft glow,
// brightest along the spear and fading to nothing at the shell's silhouette (so it has no hard edge), crawling with
// veins of electricity that run toward the point; `strength` flickers it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform vec3 core_col = vec3(1.0, 1.0, 0.97);
uniform vec3 halo_col = vec3(1.0, 0.95, 0.45);
uniform float strength = 1.0;
uniform float flow = 0.0; // effect ticks
uniform float shape = 0.0; // re-seeds the veins every 2 ticks, like the bolts

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	float fres = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec2 p = vec2(UV.x * 7.0 + shape * 3.17, UV.y * 30.0 - flow * 0.45);
	float v = vnoise(p) * 0.6 + vnoise(p * 2.3 + 11.0) * 0.4;
	float vein = 1.0 - smoothstep(0.0, 0.045, abs(v - 0.5)); // thin crawling lines where the noise crosses its middle
	float soft = pow(1.0 - fres, 1.6);
	// game (as glow.gdshader): alpha follows the light on the transparent overlay, hues linearised for Mobile
	vec3 light = (to_linear(halo_col) * soft * 0.3 + to_linear(mix(halo_col, core_col, 0.6)) * vein * soft * 0.7) * strength;
	float a = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
	ALBEDO = light / max(a, 0.001);
	ALPHA = a;
}
