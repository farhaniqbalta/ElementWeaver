shader_type spatial;
render_mode diffuse_toon, specular_disabled;
#include "res://arena/noise.gdshaderinc"
#include "res://arena/meadow.gdshaderinc"
uniform vec3 haze : source_color = vec3(0.55, 0.68, 0.85);
uniform float haze_amount = 0.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	vec3 f = meadow_fields(p);
	vec3 c = meadow_color_at(p, f, TIME);
	// Painterly strokes running with the wind; quieter in the combat space.
	vec2 sp = vec2(dot(p, WIND), dot(p, vec2(-WIND.y, WIND.x)));
	float edge = smoothstep(-2.5, -0.2, f.r);
	float s = vnoise(vec2(sp.x * 2.5, sp.y * 30.0));
	c *= mix(1.0, mix(0.96, 1.05, s), mix(0.3, 1.0, edge));
	float speck = smoothstep(0.82, 0.95, vnoise(p * 9.0));
	c = mix(c, c * 0.86, speck * mix(0.25, 0.6, edge));
	ALBEDO = mix(c, haze, haze_amount);
}
