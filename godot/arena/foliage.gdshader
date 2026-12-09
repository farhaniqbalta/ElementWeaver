shader_type spatial;
render_mode diffuse_toon, specular_disabled;
#include "res://arena/noise.gdshaderinc"
// Leaf clumps: instance colour, lumpy silhouette, a soft cool underside.
uniform vec3 under : source_color = vec3(0.30, 0.30, 0.50);
varying vec3 col;
varying float side;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * (fbm(w.xz * 3.0 + w.y * 2.0) - 0.5) * 0.45;
	col = COLOR.rgb;
	side = NORMAL.y;
}

void fragment() {
	ALBEDO = mix(col, col * under * 2.0, (1.0 - smoothstep(-0.8, 0.1, side)) * 0.35);
}
