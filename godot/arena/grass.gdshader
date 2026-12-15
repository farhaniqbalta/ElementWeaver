shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
#include "res://arena/noise.gdshaderinc"
#include "res://arena/meadow.gdshaderinc"
varying float h;
varying vec3 base;
varying float contrast;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	h = VERTEX.y;
	vec3 f = meadow_fields(origin.xz); // one fetch per vertex: the tuft's fields are its origin's
	float w = wind_wave_at(origin.xz, f.b, TIME);
	VERTEX.xz += WIND * (0.12 + 0.55 * w) * h * h; // instances are unrotated, so local x/z are world x/z
	base = meadow_color_at(origin.xz, f, TIME);
	contrast = mix(0.03, 0.24, smoothstep(-2.5, -0.5, f.r)); // calm combat space, fuller rim
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); // both faces lit like the ground
	ALBEDO = base * (1.0 + contrast * (h * 2.0 - 1.2));
}
