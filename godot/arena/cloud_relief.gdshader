shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled;
// Relief-marched cumulus bed: one plane at the bed's top; each pixel marches down the view ray
// through the cloud heightfield, shades the hit and writes its true depth, so the island's
// cliffs and the clouds overlap correctly. One pass, no slice banding, no stacked overdraw.
#include "res://arena/noise.gdshaderinc"
#include "res://arena/meadow.gdshaderinc"
#include "res://arena/cloud_common.gdshaderinc"
group_uniforms relief;
uniform float bed_bottom = -15.0; // set by cloud_bed.gd
uniform float bed_height = 12.0;
uniform int steps : hint_range(8, 96) = 48;
uniform float edge_softness : hint_range(0.05, 6.0) = 2.8; // metres of cloud behind a silhouette before it is opaque
uniform float crease_depth : hint_range(0.2, 4.0) = 0.6; // metres below the neighbours for full crease blue
uniform float terminator : hint_range(0.0, 1.0) = 0.4;    // 0 soft painterly, 1 crisp anime light/shadow edge
varying vec3 wp;

float surface(vec2 p) {
	return bed_bottom + cloud_top(p, TIME) * bed_height;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 rd = -normalize(INV_VIEW_MATRIX[2].xyz);
	if (PROJECTION_MATRIX[3][3] < 0.5) { // perspective
		rd = normalize(wp - CAMERA_POSITION_WORLD);
	}
	if (depth_fade) { // skip the march where the island is already in front of the bed
		float sd = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc = vec3(SCREEN_UV, sd) * 2.0 - 1.0;
#else
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, sd);
#endif
		vec4 sv = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
		if (sv.z / sv.w > VERTEX.z) {
			discard;
		}
	}
	float span = (bed_bottom - wp.y) / rd.y;
	float dt = span / float(steps);
	float t = dt * hash21(FRAGCOORD.xy);
	bool hit = false;
	for (int i = 0; i < steps; i++) {
		vec3 p = wp + rd * t;
		if (p.y < surface(p.xz)) {
			hit = true;
			break;
		}
		t += dt;
	}
	if (!hit) {
		discard;
	}
	float lo = t - dt;
	for (int k = 0; k < 5; k++) { // refine the hit
		float mid = 0.5 * (lo + t);
		vec3 p = wp + rd * mid;
		if (p.y < surface(p.xz)) {
			t = mid;
		} else {
			lo = mid;
		}
	}
	vec3 h = wp + rd * t;
	float top = (h.y - bed_bottom) / bed_height;
	// Broad normal sets the light/shadow masses; the fine one only ripples them.
	float eb = 3.5;
	float sx = surface(h.xz + vec2(eb, 0.0)), sz = surface(h.xz + vec2(0.0, eb));
	float sx2 = surface(h.xz - vec2(eb, 0.0)), sz2 = surface(h.xz - vec2(0.0, eb));
	vec3 nb = normalize(vec3(-(sx - sx2) / (2.0 * eb) * normal_strength, 1.0, -(sz - sz2) / (2.0 * eb) * normal_strength));
	float crease = smoothstep(0.0, -crease_depth, h.y - 0.25 * (sx + sz + sx2 + sz2)); // below its neighbours
	float e = 1.2;
	vec3 nf = normalize(vec3(-(surface(h.xz + vec2(e, 0.0)) - h.y) / e, 1.0, -(surface(h.xz + vec2(0.0, e)) - h.y) / e));
	vec3 n = normalize(nb + (nf - vec3(0.0, 1.0, 0.0)) * 0.35 * nb.y);
	// Silhouettes: how much cloud the ray passes through just past the hit.
	vec3 q = h + rd * edge_softness;
	float inside = clamp((surface(q.xz) - q.y) / edge_softness, 0.0, 1.0);
	float fringe = 1.0 - smoothstep(0.0, 0.6, inside);
	float lit = dot(n, normalize(sun_dir));
	lit = lit * 0.75 + n.y * 0.3 - 0.15; // painterly: tops catch skylight, only creases and undersides go blue
	float k0 = mix(-0.35, -0.05, terminator);
	float k1 = mix(0.45, 0.1, terminator);
	vec3 c = mix(shadow_color, body_color, smoothstep(k0, k1, lit));
	c = mix(c, highlight_color, smoothstep(0.45, 0.9, lit) * 0.85);
	c = mix(c, deep_color, crease * depth_tint * (1.0 - fringe)); // pastel blue between every pair of domes
	c = mix(c, highlight_color, fringe * rim_light);
	ALBEDO = c;
	ALPHA = opacity * smoothstep(0.0, 0.15, inside) * smoothstep(0.0, 0.03, top); // solid tops, soft glowing silhouettes
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(h, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DEPTH = clip.z / clip.w * 0.5 + 0.5;
#else
	DEPTH = clip.z / clip.w;
#endif
}
