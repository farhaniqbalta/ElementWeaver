shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One slice of a stacked cumulus bed: each slice keeps the part of the bed whose top is above it.
#include "res://arena/noise.gdshaderinc"
#include "res://arena/meadow.gdshaderinc"
#include "res://arena/cloud_common.gdshaderinc"
#include "res://arena/cloud_fade.gdshaderinc"
group_uniforms slices;
uniform float bed_bottom = -14.0; // set by cloud_slices.gd
uniform float bed_height = 11.0;
uniform float slice_step = 0.04;
uniform float softness : hint_range(0.01, 0.5) = 0.12;
uniform float jitter : hint_range(0.0, 1.5) = 0.8; // dithers slice steps into soft grain
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = cloud_top(wp.xz, TIME);
	float level = (wp.y - bed_bottom) / bed_height;
	float s = level + (hash21(FRAGCOORD.xy) - 0.5) * jitter * slice_step;
	float a = smoothstep(s, s + softness, t);
	if (a < 0.003) {
		discard;
	}
	// Top-surface normal from the noise's slope (two extra fetches of the main layer).
	float e = 0.8;
	float tx = cloud_top(wp.xz + vec2(e, 0.0), TIME) - t;
	float tz = cloud_top(wp.xz + vec2(0.0, e), TIME) - t;
	vec3 n = normalize(vec3(-tx * bed_height / e * normal_strength, 1.0, -tz * bed_height / e * normal_strength));
	ALBEDO = cloud_shade(n, level, clamp((t - level) / 0.3, 0.0, 1.0), 1.0 - smoothstep(0.0, 0.1, t - s));
	ALPHA = a * opacity * soft_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
}
