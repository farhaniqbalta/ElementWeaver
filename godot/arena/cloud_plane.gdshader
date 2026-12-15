shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A single subdivided plane pushed up into a cumulus bed (the cloud-bed-plane technique).
#include "res://arena/noise.gdshaderinc"
#include "res://arena/meadow.gdshaderinc"
#include "res://arena/cloud_common.gdshaderinc"
#include "res://arena/cloud_fade.gdshaderinc"
group_uniforms plane;
uniform float bed_height = 7.0;
uniform float edge_softness : hint_range(0.01, 0.5) = 0.15;
varying vec3 wp;
varying float top;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	top = cloud_top(w.xz, TIME);
	VERTEX.y += top * bed_height;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	n *= sign(n.y);
	ALBEDO = cloud_shade(n, top, 0.0, 1.0 - smoothstep(0.0, edge_softness, top));
	ALPHA = smoothstep(0.0, edge_softness, top) * opacity * soft_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
}
