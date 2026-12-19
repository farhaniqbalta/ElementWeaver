// Ice 01 · a mote of diamond dust or a glint of ice: a tiny additive camera-facing point with a four-pointed glint
// (CUSTOM.g) for the twinkle; CUSTOM.b makes it a white snowflake. COLOR.a brightness. From Fire 14's ember.gdshader, in cold colours.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://vfx/fusion/srgb.gdshaderinc"
varying vec4 cust;
varying float bright;

void vertex() {
	cust = INSTANCE_CUSTOM;
	bright = COLOR.a;
	float s = length(MODEL_MATRIX[0].xyz);
	vec4 center = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	POSITION = PROJECTION_MATRIX * (center + vec4(VERTEX.xy * s, 0.0, 0.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float core = exp(-d * d * 60.0);
	float glow = exp(-d * d * 9.0) * 0.3;
	float rays = cust.g * (exp(-abs(p.x) * 30.0) * exp(-abs(p.y) * 2.6) + exp(-abs(p.y) * 30.0) * exp(-abs(p.x) * 2.6));
	vec3 c = mix(vec3(0.4, 0.68, 1.0), vec3(0.94, 0.98, 1.0), clamp(core * 1.5 + rays, 0.0, 1.0));
	c = mix(c, vec3(1.0), cust.b);
	float flake = cust.b * exp(-d * d * 14.0) * 0.9;
	// game (as M6.5b's glow.gdshader): the overlay is transparent, so alpha follows the light and the colour is divided by
	// it (blend_add x alpha adds the same light); the hue is linearised for the Mobile renderer
	vec3 light = to_linear(c) * (core * 1.6 + glow + rays + flake) * bright;
	float a = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
	ALBEDO = light / max(a, 0.001);
	ALPHA = a;
}
