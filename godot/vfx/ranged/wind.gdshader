// Air 11 (lab air-11-palm-blast/wind.gdshader, unchanged but for the include) wind strokes in Air 06's current-ribbon texture, the owner's approved Air texture: porous, layered, silvery
// streaks flowing along each stroke. The fragment is Air 06's current.gdshader for a fine streamline (kind 0), shading
// unchanged. Like Air 06 it draws two kinds: a fine streamline (kind 0) and a broad veil (kind 1). The strokes are built
// each tick by palm_fx.gd stroke() and _band(): UV.x runs along a stroke, UV.y across it, COLOR.rgb and UV2 hold the
// stroke's seeds, COLOR.a its opacity and NORMAL.x its kind (the strokes are unshaded, so the normal is free).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://vfx/air/current/noise.gdshaderinc"

uniform float age = 0.0; // seconds
uniform float veil = 1.0; // extra opacity for broad veils, which stand alone here where Air 06 layered several
uniform float strength = 1.0; // Air 06's `opacity` uniform: palm_fx.gd raises it so single strokes read as well as Air 06's massed strands

varying vec4 seeds;
varying float extra;
varying float opacity;
varying float lift;
varying float kind;

void vertex() {
	seeds = vec4(COLOR.rgb, UV2.x);
	extra = UV2.y;
	opacity = COLOR.a;
	kind = step(0.5, NORMAL.x);
	lift = clamp((MODEL_MATRIX * vec4(VERTEX, 1.0)).y * 0.55, 0.0, 1.0);
}

void fragment() {
	float s = UV.x;
	float u = s * mix(5.0, 3.0, kind) - age * (7.0 + 5.0 * seeds.r) + extra * 17.0;
	float broad = fbm(vec2(u * 0.9, UV.y * 2.0 + seeds.g * 31.0));
	float streak = fbm(vec2(u * 0.7 + broad * 1.6, UV.y * mix(3.0, 9.0, kind) + seeds.b * 23.0));
	float edge = smoothstep(0.0, 0.7, 1.0 - abs(UV.y * 2.0 - 1.0) + (broad - 0.5) * 0.7);
	float body = mix(smoothstep(0.3, 0.72, streak * 0.55 + broad * 0.55) * 0.6,
			0.13 + 0.55 * smoothstep(0.38, 0.75, streak) * broad, kind);
	float torn = smoothstep(-0.25, 0.05, fbm(vec2(u * 1.7, seeds.a * 40.0 + UV.y)));
	float depth = 0.95; // Air 06's mid rim weight: a stroke has no surface normal

	// neutral silver-gray with a slight cool undertone; ivory only along the strongest streaks
	vec3 shadow = vec3(0.25, 0.30, 0.38);
	vec3 mid = vec3(0.68, 0.72, 0.76);
	vec3 light = vec3(0.96, 0.97, 0.97);
	vec3 tone = mix(shadow, mid, smoothstep(0.35, 0.75, broad * 0.75 + lift * 0.35));
	tone = mix(tone, light, smoothstep(0.5, 0.8, streak) * smoothstep(0.35, 0.9, seeds.g + lift * 0.3));
	ALBEDO = tone;
	// veils fade at their ends as Air 06's do, and where they turn too narrow on screen for their streaks
	float ends = mix(1.0, smoothstep(0.0, 0.22, s) * smoothstep(0.0, 0.1, 1.0 - s), kind);
	float wide = mix(1.0, smoothstep(0.2, 0.06, fwidth(UV.y)), kind);
	ALPHA = clamp(body * edge * torn * depth * ends * wide * opacity * strength * mix(1.0, veil, kind), 0.0, 0.92);
}
