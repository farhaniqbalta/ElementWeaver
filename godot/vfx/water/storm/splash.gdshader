// Short raindrop crowns on the ground, looping with the same tick as the rain.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float flow = 0.0;
uniform float cover = 4.7;
uniform float density = 0.0;
uniform float height = 3.2;
varying float alpha;
varying float age;

void vertex() {
	vec3 spot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	age = fract(INSTANCE_CUSTOM.x + flow * (0.05 + 0.02 * INSTANCE_CUSTOM.y));
	float inside = 1.0 - smoothstep(cover - 0.15, cover, length(spot.xz - NODE_POSITION_WORLD.xz));
	alpha = inside * step(INSTANCE_CUSTOM.z, density) * (1.0 - age);
	VERTEX *= (0.07 + 0.2 * age) * (0.7 + INSTANCE_CUSTOM.w * 0.6);
	VERTEX.y = 0.022;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float crown = smoothstep(0.55, 0.75, r) * (1.0 - smoothstep(0.8, 1.0, r));
	float drop = (1.0 - smoothstep(0.0, 0.4, r)) * (1.0 - smoothstep(0.1, 0.35, age));
	ALBEDO = vec3(0.74, 0.9, 1.0);
	ALPHA = max(crown * 0.3 * smoothstep(0.2, 0.8, abs(UV.x - 0.5) * 2.0), drop * 0.9) * alpha;
}
