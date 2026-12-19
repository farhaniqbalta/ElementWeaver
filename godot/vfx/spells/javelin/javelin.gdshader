// Lightning 06 · the javelin's solid body (review 2): white-hot at its heart, lemon toward its silhouette, with pulses of
// light running from the tail to the point. It materialises and breaks up through `dissolve` (a noise threshold with a
// glowing edge). The mesh is the spear built in javelin_fx.gd: UV.x round it, UV.y from the tail (0) to the point (1).
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform vec3 core_col = vec3(1.0, 1.0, 0.97);
uniform vec3 halo_col = vec3(1.0, 0.95, 0.45);
uniform float heat = 0.5; // 0 lemon-white, 1 white-hot
uniform float flow = 0.0; // effect ticks, for the pulses
uniform float dissolve = 0.0; // 0 whole, 1 gone

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	float n = vnoise(vec2(UV.x * 9.0, UV.y * 46.0)) * 0.65 + vnoise(vec2(UV.x * 23.0, UV.y * 110.0)) * 0.35;
	if (n < dissolve) {
		discard;
	}
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); // flat facets: it reads as cut crystal
	float fres = 1.0 - abs(dot(facet, normalize(VIEW)));
	float pulse = pow(0.5 + 0.5 * sin((UV.y * 7.0 - flow * 0.3) * 6.2831853), 6.0);
	vec3 heart = mix(mix(halo_col, core_col, 0.55), core_col, max(heat, pulse)); // lemon-white, white-hot in the pulses
	vec3 rim = halo_col * (0.85 + 0.15 * heat);
	vec3 col = mix(heart, rim, smoothstep(0.2, 0.7, fres));
	// a key light on the facets, so the blade's ridge and the wings' bends read even when it is white-hot
	float lit = dot(facet, normalize((VIEW_MATRIX * vec4(-0.3, 0.8, 0.5, 0.0)).xyz));
	col *= 0.72 + 0.28 * clamp(lit * 0.5 + 0.5, 0.0, 1.0);
	col = mix(col, halo_col * 1.3, (1.0 - smoothstep(dissolve, dissolve + 0.09, n)) * step(0.001, dissolve));
	ALBEDO = to_linear(col); // game: the lab's sRGB colour, for the Mobile renderer
}
