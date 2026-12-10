shader_type spatial;
#include "res://arena/noise.gdshaderinc"
render_mode unshaded;
uniform vec3 hi : source_color = vec3(0.96, 0.95, 0.92);
uniform vec3 warm : source_color = vec3(1.0, 0.93, 0.82);
uniform vec3 mid : source_color = vec3(0.80, 0.82, 0.90);
uniform vec3 lo : source_color = vec3(0.55, 0.58, 0.78);
uniform vec3 haze_col : source_color = vec3(0.38, 0.58, 0.80);
uniform vec3 sun_dir = vec3(-0.6, 0.78, -0.12);
uniform float haze_top = -4.0;
varying vec3 wn;
varying float wy;

void vertex() {
	vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * (fbm(w0.xz * 0.7 + w0.y * 0.9) - 0.5) * 0.4; // lumpy cumulus edges
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float l = dot(normalize(wn), normalize(sun_dir));
	vec3 c = mix(lo, mid, smoothstep(-0.4, 0.0, l));
	c = mix(c, hi, smoothstep(0.2, 0.5, l));
	c = mix(c, warm, smoothstep(0.7, 0.95, l) * 0.6);
	float rim = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	c = mix(c, hi, pow(rim, 3.0) * 0.45);
	c = mix(c, haze_col, clamp((haze_top - wy) / 12.0, 0.0, 0.55));
	ALBEDO = c;
}
