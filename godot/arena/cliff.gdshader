shader_type spatial;
render_mode diffuse_toon, specular_disabled;
#include "res://arena/noise.gdshaderinc"
uniform vec3 rock_lit : source_color = vec3(0.76, 0.68, 0.57);
uniform vec3 rock_mid : source_color = vec3(0.57, 0.51, 0.47);
uniform vec3 rock_dark : source_color = vec3(0.36, 0.35, 0.48);
uniform vec3 moss : source_color = vec3(0.27, 0.45, 0.30);
uniform vec3 haze : source_color = vec3(0.55, 0.68, 0.85);
uniform float haze_amount = 0.0;
uniform float moss_depth = 0.55;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float y = wp.y;
	float a = wp.x + wp.z;
	float strata = vnoise(vec2(a * 0.6, y * 5.0));
	float bands = smoothstep(0.35, 0.65, fract(y * 1.6 + vnoise(vec2(a * 0.5, 0.0)) * 0.8));
	vec3 c = mix(rock_mid, rock_lit, clamp(bands * 0.6 + strata * 0.4 - 0.15, 0.0, 1.0));
	c = mix(c, rock_dark, (1.0 - smoothstep(-4.5, -1.0, y)) * 0.55);
	float m = smoothstep(-moss_depth - vnoise(vec2(a * 3.0, 0.0)) * 0.5, -0.05, y);
	c = mix(c, moss, m);
	c = mix(c, haze, clamp(haze_amount + (1.0 - smoothstep(-6.0, -2.0, y)) * 0.25, 0.0, 1.0));
	ALBEDO = c;
}
