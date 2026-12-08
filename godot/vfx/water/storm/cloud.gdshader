// One billowing puff of the storm mass. INSTANCE_CUSTOM: size, seed, near-side amount, tower amount.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://vfx/water/noise.gdshaderinc"
#include "res://vfx/water/storm/lump.gdshaderinc"

uniform float flow = 0.0;
uniform float amount = 0.0;
uniform float spread = 1.0;
varying float seed;
varying float near;
varying float tower;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	near = INSTANCE_CUSTOM.z;
	tower = INSTANCE_CUSTOM.w;
	vec3 home = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - NODE_POSITION_WORLD;
	float turn = flow * 0.0022 * (1.2 - length(home.xz) / 5.0);
	vec2 xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * home.xz;
	xz *= storm_lump(xz, flow);
	vec3 centre = NODE_POSITION_WORLD + vec3(xz.x * spread, home.y + sin(flow * 0.025 + seed * 20.0) * 0.08, xz.y * spread);
	float size = INSTANCE_CUSTOM.x * (0.55 + 0.45 * min(spread, 1.0)) * (1.0 + 0.06 * sin(flow * 0.031 + seed * 40.0));
	vec3 world = centre + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size * 1.35 + INV_VIEW_MATRIX[1].xyz * VERTEX.y * size * 0.9;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float n = fbm(vec3(p * 2.1 + seed * 31.0, flow * 0.006));
	float fine = fbm(vec3(p * 5.5 - seed * 17.0, flow * 0.011));
	float body = 1.0 - smoothstep(0.45, 1.0, length(p) + (n - 0.5) * 0.85 + (fine - 0.5) * 0.35);
	float top = clamp(0.5 - p.y * 0.75 + (n - 0.5) * 0.9, 0.0, 1.0);
	vec3 col = mix(vec3(0.055, 0.085, 0.16), vec3(0.24, 0.32, 0.46), top);
	col = mix(col, vec3(0.52, 0.62, 0.76), smoothstep(0.62, 1.0, top) * (0.35 + 0.65 * tower) * (1.0 - near));
	col *= 0.9 + 0.2 * fine;
	ALBEDO = col;
	ALPHA = body * amount * mix(0.86, 0.16, smoothstep(0.2, 0.7, near));
}
