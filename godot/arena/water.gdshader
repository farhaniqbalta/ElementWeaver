shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://arena/noise.gdshaderinc"
uniform float fall = 0.0;
uniform vec3 deep : source_color = vec3(0.17, 0.48, 0.56);
uniform vec3 light : source_color = vec3(0.42, 0.72, 0.76);
uniform vec3 foam : source_color = vec3(0.86, 0.92, 0.93);

void fragment() {
	float t = TIME * mix(0.6, 1.6, fall);
	float s = vnoise(vec2(UV.x * 6.0, UV.y * 3.0 - t * 4.0));
	float s2 = vnoise(vec2(UV.x * 14.0, UV.y * mix(1.5, 6.0, fall) - t * 7.0));
	vec3 c = mix(deep, light, smoothstep(0.4, 0.8, s));
	float edge = smoothstep(0.3, 0.5, abs(UV.x - 0.5));
	c = mix(c, foam, max(edge * 0.6, smoothstep(0.7, 0.9, s2) * (0.4 + fall * 0.6)));
	c = mix(c, foam, fall * 0.4);
	ALBEDO = c;
	ALPHA = fall > 0.5 ? (1.0 - smoothstep(0.7, 1.0, UV.y)) * 0.92 : 0.94;
}
