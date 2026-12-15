shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled;
// Relief-marched cumulus bed: one plane at the bed's top; each pixel marches down the view ray
// through the cloud heightfield, shades the hit and writes its true depth, so the island's
// cliffs and the clouds overlap correctly. One pass, no slice banding, no stacked overdraw.
// No depth texture (a depth copy and a split render pass on Mobile): where the island's top is in
// front, the ray is known to be blocked from the baked rim distance; elsewhere the written depth
// and the ordinary depth test sort the bed against cliffs, trees and islets.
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
uniform float island_top_y = 0.0; // the island's flat top (arena_stage.gd), which hides the bed inside its rim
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
	// The island's top crosses this ray before the bed does: skip the march (10 cm inside the rim,
	// edge_sdf is 1 at the rim; the thin band left is sorted by the depth test).
	vec3 top_p = wp + rd * ((island_top_y - wp.y) / rd.y);
	if (edge_sdf(top_p.xz) < 0.9) {
		discard;
	}
	float span = (bed_bottom - wp.y) / rd.y;
	float dt = span / float(steps);
	float h0 = hash21(FRAGCOORD.xy);
	// No dome rises above cloud_ceiling(): begin at the first step that can reach one. The steps
	// taken are the same ones as from the top, so the hit does not change.
	float t_ceiling = (bed_bottom + cloud_ceiling() * bed_height - wp.y) / rd.y;
	int first = clamp(int(floor(t_ceiling / dt)), 0, steps);
	float t = (float(first) + h0) * dt;
	bool hit = false;
	for (int i = first; i < steps; i++) {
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
