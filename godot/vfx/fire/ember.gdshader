// Fire 15 ember spark: tiny additive camera-facing dot. CUSTOM.g heat, COLOR.a brightness.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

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
	float d = length(UV * 2.0 - 1.0);
	float core = smoothstep(1.0, 0.0, d);
	vec3 c = mix(vec3(0.9, 0.25, 0.05), vec3(1.0, 0.85, 0.45), cust.g);
	ALBEDO = c * core * core * bright * 1.6;
	ALPHA = 1.0;
}
