// Air material: porous, layered, silvery current ribbons. UV2.x: 0 = fine streamline, 1 = broad veil.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "noise.gdshaderinc"
#include "path.gdshaderinc"

uniform float opacity = 1.0;
uniform float link = 0.0;   // carry: the palm-to-target current

varying vec4 seeds;
varying float kind;
varying float extra;
varying float rim;
varying float lift;

void vertex() {
	seeds = COLOR;
	kind = UV2.x;
	extra = UV2.y;
	vec3 normal;
	VERTEX = ribbon(UV, COLOR, UV2.y, kind, normal);
	vec3 view_normal = normalize((MODELVIEW_MATRIX * vec4(normal, 0.0)).xyz);
	rim = 1.0 - abs(dot(view_normal, normalize(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)));
	lift = clamp(VERTEX.y * 0.55, 0.0, 1.0);
}

void fragment() {
	float s = UV.x;
	float u = s * mix(5.0, 3.0, kind) - age * (7.0 + 5.0 * seeds.r) + extra * 17.0;
	float broad = fbm(vec2(u * 0.9, UV.y * 2.0 + seeds.g * 31.0));
	float streak = fbm(vec2(u * 0.7 + broad * 1.6, UV.y * mix(3.0, 9.0, kind) + seeds.b * 23.0));
	float edge = smoothstep(0.0, 0.7, 1.0 - abs(UV.y * 2.0 - 1.0) + (broad - 0.5) * 0.7);
	float ends = smoothstep(0.0, move == 2 || move == 3 || move == 6 ? 0.05 : 0.22, s) * smoothstep(0.0, move == 2 ? 0.02 : 0.1, 1.0 - s);
	float body = mix(smoothstep(0.3, 0.72, streak * 0.55 + broad * 0.55) * 0.6,
			0.13 + 0.55 * smoothstep(0.38, 0.75, streak) * broad, kind);
	float torn = smoothstep(breakup * 1.15 - 0.25, breakup * 1.15 + 0.05, fbm(vec2(u * 1.7, seeds.a * 40.0 + UV.y)));
	if (move == 2) { // the gale also breaks from the caster end toward the tip
		float x = mix(gale_tail(), gale_head(), s);
		torn *= mix(1.0, smoothstep(0.35, 0.65, broad + (x - gale_tail()) * 0.5), smoothstep(0.28, 0.4, age));
	}
	// move 1: faces turned toward the camera thin out so the caster stays visible, the silhouette stays dense
	float depth = move == 1 ? mix(0.18, 1.6, rim) : (move == 2 ? mix(0.45, 1.15, rim) : mix(0.75, 1.15, rim));

	float front = move == 2 ? smoothstep(gale_head() - 1.0, gale_head() - 0.25, mix(gale_tail(), gale_head(), s)) : 0.0;
	depth *= 1.0 + 0.8 * front; // the rounded leading face reads apart from the wake

	// neutral silver-gray with a slight cool undertone; ivory only along the strongest streaks
	vec3 shadow = vec3(0.25, 0.30, 0.38);
	vec3 mid = vec3(0.68, 0.72, 0.76);
	vec3 light = vec3(0.96, 0.97, 0.97);
	vec3 tone = mix(shadow, mid, smoothstep(0.35, 0.75, broad * 0.75 + lift * 0.35));
	tone = mix(tone, light, smoothstep(0.5, 0.8, streak) * smoothstep(0.35, 0.9, seeds.g + lift * 0.3));
	ALBEDO = mix(tone, light, front * 0.55);
	if (move == 1 && extra > 0.9) depth *= 1.5; // readable ground footprint
	// strands join one by one while gathering, so the coil at the palm stays porous instead of stacking to solid white
	if (move == 4 && extra < 0.22) depth *= link;
	else if (move != 1) depth *= smoothstep(seeds.r - 0.08, seeds.r + 0.02, mix(0.08, 1.1, gather * gather)) * mix(0.5, 1.0, smoothstep(0.55, 1.0, gather));
	ALPHA = clamp(body * edge * ends * torn * depth * opacity, 0.0, 0.92);
}
