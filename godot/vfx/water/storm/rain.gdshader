// Slanted streaks in uneven curtains. Instance origin = ground spot, INSTANCE_CUSTOM = seeds.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://vfx/water/noise.gdshaderinc"

uniform float flow = 0.0;
uniform float cover = 4.7;
uniform float density = 0.0;
uniform float height = 3.2;
varying float alpha;

void vertex() {
	vec3 spot;
	spot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; // this instance's ground spot
	vec3 local = inverse(mat3(MODEL_MATRIX)) * (spot - NODE_POSITION_WORLD);
	float fall = fract(INSTANCE_CUSTOM.x + flow * (0.042 + 0.016 * INSTANCE_CUSTOM.y));
	float y = height * (1.0 - fall);
	// curtains drift across the footprint
	float band = fbm(vec3(spot.x * 0.75 - flow * 0.012, spot.z * 0.75 + flow * 0.004, 2.0));
	float inside = 1.0 - smoothstep(cover - 0.12, cover + 0.06, length(local.xz));
	alpha = inside * step(INSTANCE_CUSTOM.z, density) * (0.12 + 0.75 * smoothstep(0.38, 0.68, band))
			* smoothstep(0.0, 0.12, fall) * (1.0 - smoothstep(0.93, 1.0, fall));
	float len = 0.34 + 0.26 * INSTANCE_CUSTOM.w;
	vec3 down = normalize(vec3(0.2, -1.0, 0.04));
	vec3 side = normalize(cross(down, INV_VIEW_MATRIX[2].xyz));
	vec3 world = spot + vec3(-y * 0.2, y, 0.0) + down * VERTEX.y * -len + side * VERTEX.x * 0.018;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float taper = 1.0 - abs(UV.y - 0.5) * 1.6;
	ALBEDO = vec3(0.66, 0.82, 0.98);
	ALPHA = clamp(alpha * taper, 0.0, 1.0) * 0.72;
}
